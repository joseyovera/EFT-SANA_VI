# ------------------------------------------------------------
# Lo que activa cada función (los "timbres" del punto 2.4)
#
#   DynamoDB Streams → cuando algo CAMBIA en una tabla
#   EventBridge      → a una HORA programada
# ------------------------------------------------------------

# ---------- Streams: Citas → Notificar cita ----------
resource "aws_lambda_event_source_mapping" "citas" {
  event_source_arn  = local.datos.tabla_citas_stream
  function_name     = aws_lambda_function.funciones["notificar-cita"].arn
  starting_position = "LATEST"

  maximum_retry_attempts         = 2
  bisect_batch_on_function_error = true

  # Si después de los reintentos sigue fallando, va a la cola SQS
  destination_config {
    on_failure {
      destination_arn = aws_sqs_queue.reintentos.arn
    }
  }
}

# ---------- Streams: Inventario → Alerta de inventario ----------
resource "aws_lambda_event_source_mapping" "inventario" {
  event_source_arn  = local.datos.tabla_inventario_stream
  function_name     = aws_lambda_function.funciones["alerta-inventario"].arn
  starting_position = "LATEST"

  maximum_retry_attempts         = 2
  bisect_batch_on_function_error = true

  destination_config {
    on_failure {
      destination_arn = aws_sqs_queue.reintentos.arn
    }
  }
}

# ---------- EventBridge: los horarios ----------
# EventBridge usa hora UTC. Chile en verano es UTC-3:
#   8:00 Chile  = 11:00 UTC
#   9:00 Chile  = 12:00 UTC
#   20:00 Chile = 23:00 UTC
locals {
  horarios = {
    recordatorio-citas = {
      descripcion = "Todos los días a las 8:00 (hora de Chile)"
      expresion   = "cron(0 11 * * ? *)"
    }
    facturas-por-vencer = {
      descripcion = "Todos los días a las 9:00 (hora de Chile)"
      expresion   = "cron(0 12 * * ? *)"
    }
    reportes-automaticos = {
      descripcion = "Último día de cada mes a las 20:00 (hora de Chile)"
      expresion   = "cron(0 23 L * ? *)"
    }
  }
}

resource "aws_cloudwatch_event_rule" "horarios" {
  for_each = local.horarios

  name                = "sanavi-${each.key}-${var.iniciales}"
  description         = each.value.descripcion
  schedule_expression = each.value.expresion
}

resource "aws_cloudwatch_event_target" "horarios" {
  for_each = local.horarios

  rule = aws_cloudwatch_event_rule.horarios[each.key].name
  arn  = aws_lambda_function.funciones[each.key].arn
}

# Permiso para que EventBridge pueda "tocar el timbre" de cada función
resource "aws_lambda_permission" "horarios" {
  for_each = local.horarios

  statement_id  = "PermitirEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.funciones[each.key].function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.horarios[each.key].arn
}
