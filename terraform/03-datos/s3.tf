# ------------------------------------------------------------
# Bucket S3 de reportes (puntos 2.4 y 3.4)
# Aquí la función "Reportes automáticos" guarda el reporte de fin de mes.
#
# Seguridad: privado, cifrado con KMS (4.5) y con versiones (4.6).
# ------------------------------------------------------------

resource "aws_s3_bucket" "reportes" {
  # El nombre de un bucket debe ser único en todo AWS,
  # por eso lleva el número de la cuenta al final.
  bucket        = "sanavi-reportes-${var.iniciales}-${data.aws_caller_identity.actual.account_id}"
  force_destroy = true # laboratorio: permite borrarlo aunque tenga archivos

  tags = {
    Name = "sanavi-reportes"
  }
}

# Nadie puede acceder desde internet
resource "aws_s3_bucket_public_access_block" "reportes" {
  bucket = aws_s3_bucket.reportes.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Guarda versiones: un archivo borrado o alterado se puede recuperar (4.6)
resource "aws_s3_bucket_versioning" "reportes" {
  bucket = aws_s3_bucket.reportes.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Cifrado con la llave KMS de datos (4.5)
resource "aws_s3_bucket_server_side_encryption_configuration" "reportes" {
  bucket = aws_s3_bucket.reportes.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.datos.arn
    }
    bucket_key_enabled = true
  }
}
