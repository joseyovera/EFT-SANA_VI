# ------------------------------------------------------------
# AWS CloudTrail (punto 4.6 de la propuesta)
# "Registra cada acción hecha sobre la infraestructura:
#  quién la hizo, cuándo y desde dónde."
#
# Los registros se guardan en un bucket S3 privado y cifrado.
# (En el Learner Lab no se puede enviar CloudTrail a CloudWatch.)
# ------------------------------------------------------------

data "aws_caller_identity" "actual" {}

# ---------- Bucket donde CloudTrail guarda los registros ----------
resource "aws_s3_bucket" "auditoria" {
  bucket        = "sanavi-auditoria-${var.iniciales}-${data.aws_caller_identity.actual.account_id}"
  force_destroy = true # laboratorio: permite borrarlo aunque tenga registros
}

resource "aws_s3_bucket_public_access_block" "auditoria" {
  bucket = aws_s3_bucket.auditoria.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "auditoria" {
  bucket = aws_s3_bucket.auditoria.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Permiso para que el servicio CloudTrail pueda escribir en el bucket
data "aws_iam_policy_document" "auditoria" {
  statement {
    sid       = "CloudTrailRevisaPermisos"
    actions   = ["s3:GetBucketAcl"]
    resources = [aws_s3_bucket.auditoria.arn]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }

  statement {
    sid       = "CloudTrailEscribeRegistros"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.auditoria.arn}/AWSLogs/${data.aws_caller_identity.actual.account_id}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }
}

resource "aws_s3_bucket_policy" "auditoria" {
  bucket = aws_s3_bucket.auditoria.id
  policy = data.aws_iam_policy_document.auditoria.json
}

# ---------- El registro de auditoría ----------
resource "aws_cloudtrail" "sanavi" {
  name           = "sanavi-auditoria-${var.iniciales}"
  s3_bucket_name = aws_s3_bucket.auditoria.id

  include_global_service_events = true
  is_multi_region_trail         = false

  # Firma digital de cada archivo de registro: permite comprobar
  # que nadie los alteró (punto 4.6: integridad)
  enable_log_file_validation = true

  depends_on = [aws_s3_bucket_policy.auditoria]
}
