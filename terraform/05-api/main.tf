# ------------------------------------------------------------
# Capa 05 - API Gateway REST (puntos 2.2, 3.5 y 4.2 de la propuesta)
#
#   Pacientes (web y app)
#        │  HTTPS (TLS, punto 4.4)
#        ▼
#   AWS WAF ─ protege (waf.tf)
#        ▼
#   API Gateway "sanavi-api-jy"  · etapa v1 · límite de tráfico
#   │  Autorizador: revisa el token JWT con Keycloak (autorizador.tf)
#   │
#   ├── POST /funciones/recordatorio  → Lambda Recordatorio de citas
#   ├── POST /funciones/facturas      → Lambda Facturas por vencer
#   ├── POST /funciones/reportes      → Lambda Reportes automáticos
#   ├── ANY  /auth/{todo}             → ALB público → Keycloak (inicio de sesión, sin token)
#   └── ANY  /{todo}                  → ALB público → microservicios del clúster
#
# Las rutas al ALB se activan cuando exista el ALB (fase del clúster).
# ------------------------------------------------------------

locals {
  usar_alb         = var.url_alb_publico != ""
  usar_autorizador = var.url_keycloak != ""

  # Con autorizador, cada ruta exige token; sin él (aún sin Keycloak), no
  tipo_autorizacion = local.usar_autorizador ? "CUSTOM" : "NONE"
  id_autorizador    = local.usar_autorizador ? aws_api_gateway_authorizer.keycloak[0].id : null

  serverless = data.terraform_remote_state.serverless.outputs

  # Las 3 funciones programadas que también se pueden activar a pedido
  rutas_funciones = {
    recordatorio = "recordatorio-citas"
    facturas     = "facturas-por-vencer"
    reportes     = "reportes-automaticos"
  }
}

# ---------- Leer la capa serverless ----------
data "terraform_remote_state" "serverless" {
  backend = "local"
  config = {
    path = "../04-serverless/terraform.tfstate"
  }
}

# ---------- La API ----------
resource "aws_api_gateway_rest_api" "sanavi" {
  name        = "sanavi-api-${var.iniciales}"
  description = "Puerta de entrada de los pacientes a la plataforma SanaVI"

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

# ============================================================
# Rutas hacia las funciones Lambda: POST /funciones/{nombre}
# ============================================================
resource "aws_api_gateway_resource" "funciones" {
  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  parent_id   = aws_api_gateway_rest_api.sanavi.root_resource_id
  path_part   = "funciones"
}

resource "aws_api_gateway_resource" "funcion" {
  for_each = local.rutas_funciones

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  parent_id   = aws_api_gateway_resource.funciones.id
  path_part   = each.key
}

resource "aws_api_gateway_method" "funcion" {
  for_each = local.rutas_funciones

  rest_api_id   = aws_api_gateway_rest_api.sanavi.id
  resource_id   = aws_api_gateway_resource.funcion[each.key].id
  http_method   = "POST"
  authorization = local.tipo_autorizacion
  authorizer_id = local.id_autorizador
}

# Integración directa con la Lambda: API Gateway la ejecuta
# y devuelve lo que la función responde
resource "aws_api_gateway_integration" "funcion" {
  for_each = local.rutas_funciones

  rest_api_id             = aws_api_gateway_rest_api.sanavi.id
  resource_id             = aws_api_gateway_resource.funcion[each.key].id
  http_method             = aws_api_gateway_method.funcion[each.key].http_method
  type                    = "AWS"
  integration_http_method = "POST"
  uri                     = "arn:aws:apigateway:${var.region}:lambda:path/2015-03-31/functions/${local.serverless.arn_funciones[each.value]}/invocations"
}

resource "aws_api_gateway_method_response" "funcion" {
  for_each = local.rutas_funciones

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  resource_id = aws_api_gateway_resource.funcion[each.key].id
  http_method = aws_api_gateway_method.funcion[each.key].http_method
  status_code = "200"
}

resource "aws_api_gateway_integration_response" "funcion" {
  for_each = local.rutas_funciones

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  resource_id = aws_api_gateway_resource.funcion[each.key].id
  http_method = aws_api_gateway_method.funcion[each.key].http_method
  status_code = aws_api_gateway_method_response.funcion[each.key].status_code

  depends_on = [aws_api_gateway_integration.funcion]
}

# Permiso para que API Gateway pueda ejecutar cada función
resource "aws_lambda_permission" "api_funciones" {
  for_each = local.rutas_funciones

  statement_id  = "PermitirApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = local.serverless.arn_funciones[each.value]
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.sanavi.execution_arn}/*/POST/funciones/${each.key}"
}

# ============================================================
# Rutas hacia el clúster (ALB público) — se activan con url_alb_publico
# ============================================================

# --- /auth/{todo}: inicio de sesión en Keycloak, SIN token (para obtenerlo) ---
resource "aws_api_gateway_resource" "auth" {
  count = local.usar_alb ? 1 : 0

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  parent_id   = aws_api_gateway_rest_api.sanavi.root_resource_id
  path_part   = "auth"
}

resource "aws_api_gateway_resource" "auth_todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  parent_id   = aws_api_gateway_resource.auth[0].id
  path_part   = "{proxy+}"
}

resource "aws_api_gateway_method" "auth_todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id   = aws_api_gateway_rest_api.sanavi.id
  resource_id   = aws_api_gateway_resource.auth_todo[0].id
  http_method   = "ANY"
  authorization = "NONE"

  request_parameters = {
    "method.request.path.proxy" = true
  }
}

resource "aws_api_gateway_integration" "auth_todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id             = aws_api_gateway_rest_api.sanavi.id
  resource_id             = aws_api_gateway_resource.auth_todo[0].id
  http_method             = aws_api_gateway_method.auth_todo[0].http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "ANY"
  uri                     = "${var.url_alb_publico}/auth/{proxy}"

  request_parameters = {
    "integration.request.path.proxy" = "method.request.path.proxy"
  }
}

# --- /{todo}: los microservicios del clúster, CON token ---
resource "aws_api_gateway_resource" "todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  parent_id   = aws_api_gateway_rest_api.sanavi.root_resource_id
  path_part   = "{proxy+}"
}

resource "aws_api_gateway_method" "todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id   = aws_api_gateway_rest_api.sanavi.id
  resource_id   = aws_api_gateway_resource.todo[0].id
  http_method   = "ANY"
  authorization = local.tipo_autorizacion
  authorizer_id = local.id_autorizador

  request_parameters = {
    "method.request.path.proxy" = true
  }
}

resource "aws_api_gateway_integration" "todo" {
  count = local.usar_alb ? 1 : 0

  rest_api_id             = aws_api_gateway_rest_api.sanavi.id
  resource_id             = aws_api_gateway_resource.todo[0].id
  http_method             = aws_api_gateway_method.todo[0].http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "ANY"
  uri                     = "${var.url_alb_publico}/{proxy}"

  request_parameters = {
    "integration.request.path.proxy" = "method.request.path.proxy"
  }
}

# ============================================================
# Publicación de la API: etapa "v1" con límite de tráfico
# ============================================================
resource "aws_api_gateway_deployment" "sanavi" {
  rest_api_id = aws_api_gateway_rest_api.sanavi.id

  # Si cambia alguna ruta, se vuelve a publicar sola
  triggers = {
    cambios = sha1(jsonencode([
      aws_api_gateway_integration.funcion,
      aws_api_gateway_integration_response.funcion,
      aws_api_gateway_integration.auth_todo,
      aws_api_gateway_integration.todo,
      aws_api_gateway_authorizer.keycloak,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_integration.funcion,
    aws_api_gateway_integration_response.funcion,
    aws_api_gateway_integration.auth_todo,
    aws_api_gateway_integration.todo,
  ]
}

resource "aws_api_gateway_stage" "v1" {
  rest_api_id   = aws_api_gateway_rest_api.sanavi.id
  deployment_id = aws_api_gateway_deployment.sanavi.id
  stage_name    = "v1"
}

# Límite de tráfico para toda la API (punto 3.5)
resource "aws_api_gateway_method_settings" "limites" {
  rest_api_id = aws_api_gateway_rest_api.sanavi.id
  stage_name  = aws_api_gateway_stage.v1.stage_name
  method_path = "*/*"

  settings {
    throttling_rate_limit  = var.limite_por_segundo
    throttling_burst_limit = var.limite_rafaga
    metrics_enabled        = true # métricas de la API en CloudWatch
  }
}
