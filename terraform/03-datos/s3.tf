# ------------------------------------------------------------
# Bucket S3 de reportes (puntos 2.4 y 3.4)
# Aquí la función "Reportes automáticos" guarda el reporte de fin de mes.
#
# Seguridad: privado, cifrado con KMS (4.5) y con versiones (4.6).
#
# Nota del laboratorio: el Learner Lab tiene una política de la
# organización (SCP) que prohíbe la lectura "GetBucketObjectLockConfiguration".
# El recurso aws_s3_bucket siempre hace esa lectura y por eso falla.
# Solución: Terraform crea el bucket llamando a la AWS CLI, y el
# resto (bloqueo público, versiones y cifrado) se configura con
# recursos normales de Terraform. En producción se usaría aws_s3_bucket.
# ------------------------------------------------------------

locals {
  # El nombre de un bucket debe ser único en todo AWS,
  # por eso lleva el número de la cuenta al final.
  nombre_bucket_reportes = "sanavi-reportes-${var.iniciales}-${data.aws_caller_identity.actual.account_id}"
}

resource "terraform_data" "bucket_reportes" {
  input = local.nombre_bucket_reportes

  # Crea el bucket solo si todavía no existe
  provisioner "local-exec" {
    command = "aws s3api head-bucket --bucket ${self.input} || aws s3api create-bucket --bucket ${self.input} --region us-east-1"
  }

  # Al destruir: vacía y borra el bucket (laboratorio)
  provisioner "local-exec" {
    when       = destroy
    command    = "aws s3 rb s3://${self.input} --force"
    on_failure = continue
  }
}

# Nadie puede acceder desde internet
resource "aws_s3_bucket_public_access_block" "reportes" {
  bucket = terraform_data.bucket_reportes.output

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Guarda versiones: un archivo borrado o alterado se puede recuperar (4.6)
resource "aws_s3_bucket_versioning" "reportes" {
  bucket = terraform_data.bucket_reportes.output

  versioning_configuration {
    status = "Enabled"
  }
}

# Cifrado con la llave KMS de datos (4.5)
resource "aws_s3_bucket_server_side_encryption_configuration" "reportes" {
  bucket = terraform_data.bucket_reportes.output

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.datos.arn
    }
    bucket_key_enabled = true
  }
}
