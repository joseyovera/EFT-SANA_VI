# ------------------------------------------------------------
# Capa 04 - Serverless: mensajería (puntos 2.4, 2.7 y 3.5)
#
#   SNS "avisos-pacientes" ── correo (en producción también SMS)
#   SNS "alertas-farmacia" ── correo de farmacia
#   SQS "reintentos"       ── guarda los avisos que fallaron (punto 2.7)
#
#   Las 5 funciones están en lambdas.tf
#   Lo que las activa (Streams y horarios) está en eventos.tf
# ------------------------------------------------------------

locals {
  prefijo = "etfxn${var.iniciales}" # etfxnjy
}

# ---------- Leer la capa de datos ----------
data "terraform_remote_state" "datos" {
  backend = "local"
  config = {
    path = "../03-datos/terraform.tfstate"
  }
}

data "aws_iam_role" "lambda" {
  name = var.rol_lambda
}

# ---------- SNS: avisos a pacientes (correo y SMS) ----------
resource "aws_sns_topic" "pacientes" {
  name              = "sanavi-avisos-pacientes-${var.iniciales}"
  kms_master_key_id = data.terraform_remote_state.datos.outputs.kms_datos_arn
}

resource "aws_sns_topic_subscription" "pacientes_correo" {
  topic_arn = aws_sns_topic.pacientes.arn
  protocol  = "email"
  endpoint  = var.correo_avisos
}

# ---------- SNS: alertas a farmacia ----------
resource "aws_sns_topic" "farmacia" {
  name              = "sanavi-alertas-farmacia-${var.iniciales}"
  kms_master_key_id = data.terraform_remote_state.datos.outputs.kms_datos_arn
}

resource "aws_sns_topic_subscription" "farmacia_correo" {
  topic_arn = aws_sns_topic.farmacia.arn
  protocol  = "email"
  endpoint  = var.correo_avisos
}

# ---------- SQS: cola de reintentos (punto 2.7) ----------
# Si una Lambda falla, el evento no se pierde: queda guardado aquí
# por 4 días para revisarlo o volver a procesarlo.
resource "aws_sqs_queue" "reintentos" {
  name                      = "sanavi-reintentos-${var.iniciales}"
  message_retention_seconds = 345600 # 4 días
  kms_master_key_id         = data.terraform_remote_state.datos.outputs.kms_datos_arn
}
