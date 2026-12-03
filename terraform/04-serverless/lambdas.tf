# ------------------------------------------------------------
# Las 5 funciones Lambda de la propuesta (punto 2.4)
#
#   etfxnjy-notificar-cita        ← Streams de Citas
#   etfxnjy-recordatorio-citas    ← EventBridge, todos los días 8:00
#   etfxnjy-alerta-inventario     ← Streams de Inventario
#   etfxnjy-facturas-por-vencer   ← EventBridge, todos los días 9:00
#   etfxnjy-reportes-automaticos  ← EventBridge, último día del mes
#
# El código de cada una está en la carpeta lambdas/ del repositorio.
# ------------------------------------------------------------

locals {
  datos = data.terraform_remote_state.datos.outputs

  # Una entrada por función: su carpeta de código y sus variables de entorno
  funciones = {
    notificar-cita = {
      carpeta = "notificar_cita"
      variables = {
        TOPICO_PACIENTES = aws_sns_topic.pacientes.arn
      }
    }
    recordatorio-citas = {
      carpeta = "recordatorio_citas"
      variables = {
        TABLA_CITAS      = local.datos.tabla_citas
        TOPICO_PACIENTES = aws_sns_topic.pacientes.arn
      }
    }
    alerta-inventario = {
      carpeta = "alerta_inventario"
      variables = {
        TOPICO_FARMACIA = aws_sns_topic.farmacia.arn
      }
    }
    facturas-por-vencer = {
      carpeta = "facturas_por_vencer"
      variables = {
        TOPICO_PACIENTES = aws_sns_topic.pacientes.arn
        DIAS_AVISO       = "3"
      }
    }
    reportes-automaticos = {
      carpeta = "reportes_automaticos"
      variables = {
        TABLA_CITAS      = local.datos.tabla_citas
        TABLA_INVENTARIO = local.datos.tabla_inventario
        BUCKET_REPORTES  = local.datos.bucket_reportes
      }
    }
  }
}

# ---------- Empaquetar el código de cada función en un .zip ----------
data "archive_file" "codigo" {
  for_each = local.funciones

  type        = "zip"
  source_dir  = "${path.module}/../../lambdas/${each.value.carpeta}"
  output_path = "${path.module}/.build/${each.key}.zip"
}

# ---------- Registros (logs) de cada función en CloudWatch ----------
resource "aws_cloudwatch_log_group" "funciones" {
  for_each = local.funciones

  name              = "/aws/lambda/${local.prefijo}-${each.key}"
  retention_in_days = 7
}

# ---------- Las funciones ----------
resource "aws_lambda_function" "funciones" {
  for_each = local.funciones

  function_name = "${local.prefijo}-${each.key}"
  role          = data.aws_iam_role.lambda.arn
  runtime       = var.runtime
  handler       = "lambda_function.lambda_handler"

  filename         = data.archive_file.codigo[each.key].output_path
  source_code_hash = data.archive_file.codigo[each.key].output_base64sha256

  memory_size = 128
  timeout     = 30

  environment {
    variables = each.value.variables
  }

  # Si falla una ejecución activada por EventBridge,
  # el evento queda en la cola de reintentos (punto 2.7)
  dead_letter_config {
    target_arn = aws_sqs_queue.reintentos.arn
  }

  depends_on = [aws_cloudwatch_log_group.funciones]
}
