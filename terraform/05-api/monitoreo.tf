# ------------------------------------------------------------
# Monitoreo: panel y alarmas de CloudWatch (punto 3.7 de la propuesta)
#
# Panel (dashboard) "sanavi-operacion-jy" con las métricas clave:
#   - API Gateway: peticiones, errores 4XX y 5XX, latencia
#   - Lambdas: invocaciones, errores y duración
#   - RDS: uso de CPU y conexiones de las dos bases de datos
#
# Alarmas que avisan por correo al equipo de operación:
#   - API Gateway con errores 5XX (fallas del lado del servidor)
#   - Cualquier Lambda con errores
#   - CPU de la base de datos clínica sobre 80 %
# ------------------------------------------------------------

variable "correo_alertas" {
  description = "Correo del equipo de operación que recibe las alarmas (vacío = sin correo)"
  type        = string
  default     = ""
}

locals {
  nombre_api = aws_api_gateway_rest_api.sanavi.name
  lambdas    = local.serverless.funciones_lambda
  bases_rds = [
    "sanavi-historia-clinica-${var.iniciales}",
    "sanavi-facturacion-${var.iniciales}",
  ]
}

# ---------- Tema SNS para las alarmas de operación ----------
resource "aws_sns_topic" "operacion" {
  name = "sanavi-alertas-operacion-${var.iniciales}"
}

resource "aws_sns_topic_subscription" "operacion" {
  count = var.correo_alertas != "" ? 1 : 0

  topic_arn = aws_sns_topic.operacion.arn
  protocol  = "email"
  endpoint  = var.correo_alertas
}

# ---------- Alarma 1: errores 5XX en API Gateway ----------
resource "aws_cloudwatch_metric_alarm" "api_5xx" {
  alarm_name          = "sanavi-api-errores-5xx-${var.iniciales}"
  alarm_description   = "API Gateway respondió más de 5 errores 5XX en 5 minutos"
  namespace           = "AWS/ApiGateway"
  metric_name         = "5XXError"
  dimensions          = { ApiName = local.nombre_api }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.operacion.arn]
}

# ---------- Alarma 2: errores en cada función Lambda ----------
resource "aws_cloudwatch_metric_alarm" "lambda_errores" {
  for_each = toset(local.lambdas)

  alarm_name          = "${each.value}-errores"
  alarm_description   = "La función ${each.value} tuvo errores en los últimos 5 minutos"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = each.value }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.operacion.arn]
}

# ---------- Alarma 3: CPU alta en la base de datos clínica ----------
resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  alarm_name          = "sanavi-historia-clinica-cpu-alta-${var.iniciales}"
  alarm_description   = "La base de datos clínica superó el 80 % de CPU durante 10 minutos"
  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  dimensions          = { DBInstanceIdentifier = local.bases_rds[0] }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.operacion.arn]
}

# ---------- Panel de operación ----------
resource "aws_cloudwatch_dashboard" "sanavi" {
  dashboard_name = "sanavi-operacion-${var.iniciales}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "API Gateway - peticiones y errores"
          region = var.region
          stat   = "Sum"
          period = 60
          metrics = [
            ["AWS/ApiGateway", "Count", "ApiName", local.nombre_api],
            ["AWS/ApiGateway", "4XXError", "ApiName", local.nombre_api],
            ["AWS/ApiGateway", "5XXError", "ApiName", local.nombre_api],
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "API Gateway - latencia (ms)"
          region  = var.region
          stat    = "Average"
          period  = 60
          metrics = [["AWS/ApiGateway", "Latency", "ApiName", local.nombre_api]]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 8
        height = 6
        properties = {
          title   = "Lambdas - invocaciones"
          region  = var.region
          stat    = "Sum"
          period  = 300
          metrics = [for f in local.lambdas : ["AWS/Lambda", "Invocations", "FunctionName", f]]
        }
      },
      {
        type   = "metric"
        x      = 8
        y      = 6
        width  = 8
        height = 6
        properties = {
          title   = "Lambdas - errores"
          region  = var.region
          stat    = "Sum"
          period  = 300
          metrics = [for f in local.lambdas : ["AWS/Lambda", "Errors", "FunctionName", f]]
        }
      },
      {
        type   = "metric"
        x      = 16
        y      = 6
        width  = 8
        height = 6
        properties = {
          title   = "Lambdas - duración (ms)"
          region  = var.region
          stat    = "Average"
          period  = 300
          metrics = [for f in local.lambdas : ["AWS/Lambda", "Duration", "FunctionName", f]]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6
        properties = {
          title   = "RDS - uso de CPU (%)"
          region  = var.region
          stat    = "Average"
          period  = 300
          metrics = [for b in local.bases_rds : ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", b]]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 12
        width  = 12
        height = 6
        properties = {
          title   = "RDS - conexiones abiertas"
          region  = var.region
          stat    = "Average"
          period  = 300
          metrics = [for b in local.bases_rds : ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", b]]
        }
      },
    ]
  })
}
