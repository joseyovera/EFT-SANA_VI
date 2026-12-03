# ------------------------------------------------------------
# Autorizador de API Gateway (punto 4.2 de la propuesta)
#
# "API Gateway rechaza cualquier solicitud sin un token válido."
# Esta pieza es el guardia de la puerta: antes de cada pedido,
# pregunta a Keycloak si el token JWT es válido.
#
# Se activa cuando url_keycloak tiene valor (después de la fase del clúster).
# Su código está en lambdas/autorizador.
# ------------------------------------------------------------

data "aws_iam_role" "lambda" {
  name = var.rol_lambda
}

data "archive_file" "autorizador" {
  type        = "zip"
  source_dir  = "${path.module}/../../lambdas/autorizador"
  output_path = "${path.module}/.build/autorizador.zip"
}

resource "aws_lambda_function" "autorizador" {
  count = local.usar_autorizador ? 1 : 0

  function_name = "etfxn${var.iniciales}-autorizador"
  description   = "Guardia de API Gateway: valida el token JWT con Keycloak"
  role          = data.aws_iam_role.lambda.arn
  runtime       = var.runtime
  handler       = "lambda_function.lambda_handler"

  filename         = data.archive_file.autorizador.output_path
  source_code_hash = data.archive_file.autorizador.output_base64sha256

  memory_size = 128
  timeout     = 10

  environment {
    variables = {
      URL_USERINFO = "${var.url_keycloak}/realms/sanavi/protocol/openid-connect/userinfo"
    }
  }
}

resource "aws_api_gateway_authorizer" "keycloak" {
  count = local.usar_autorizador ? 1 : 0

  name            = "keycloak-jwt"
  rest_api_id     = aws_api_gateway_rest_api.sanavi.id
  type            = "TOKEN"
  identity_source = "method.request.header.Authorization"
  authorizer_uri  = aws_lambda_function.autorizador[0].invoke_arn

  # Recuerda la respuesta 5 minutos para no preguntar en cada pedido
  authorizer_result_ttl_in_seconds = 300
}

# Permiso para que API Gateway pueda llamar al autorizador
resource "aws_lambda_permission" "autorizador" {
  count = local.usar_autorizador ? 1 : 0

  statement_id  = "PermitirApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.autorizador[0].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.sanavi.execution_arn}/authorizers/*"
}
