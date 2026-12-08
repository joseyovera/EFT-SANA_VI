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
# Nota del laboratorio: igual que en la capa 03, el Learner Lab tiene
# una SCP que prohíbe la lectura "GetBucketObjectLockConfiguration" que
# hace el recurso aws_s3_bucket. Por eso el bucket se crea con la
# AWS CLI desde Terraform. En producción se usaría aws_s3_bucket.
locals {
  nombre_bucket_auditoria = "sanavi-auditoria-${var.iniciales}-${data.aws_caller_identity.actual.account_id}"
  arn_bucket_auditoria    = "arn:aws:s3:::${local.nombre_bucket_auditoria}"
}

resource "terraform_data" "bucket_auditoria" {
  input = local.nombre_bucket_auditoria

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

resource "aws_s3_bucket_public_access_block" "auditoria" {
  bucket = terraform_data.bucket_auditoria.output

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "auditoria" {
  bucket = terraform_data.bucket_auditoria.output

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
    resources = [local.arn_bucket_auditoria]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }

  statement {
    sid       = "CloudTrailEscribeRegistros"
    actions   = ["s3:PutObject"]
    resources = ["${local.arn_bucket_auditoria}/AWSLogs/${data.aws_caller_identity.actual.account_id}/*"]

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
  bucket = terraform_data.bucket_auditoria.output
  policy = data.aws_iam_policy_document.auditoria.json
}

# ---------- El registro de auditoría ----------
resource "aws_cloudtrail" "sanavi" {
  name           = "sanavi-auditoria-${var.iniciales}"
  s3_bucket_name = terraform_data.bucket_auditoria.output

  include_global_service_events = true
  is_multi_region_trail         = false

  # Firma digital de cada archivo de registro: permite comprobar
  # que nadie los alteró (punto 4.6: integridad)
  enable_log_file_validation = true

  depends_on = [aws_s3_bucket_policy.auditoria]
}
