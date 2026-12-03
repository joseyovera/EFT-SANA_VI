# ------------------------------------------------------------
# Las 3 tablas DynamoDB de la propuesta (puntos 2.3 y 3.4)
#
#   Citas            → con Streams: activa "Notificar cita"
#   Inventario       → con Streams: activa "Alerta de inventario"
#   Copia del legado → la usa el Circuit Breaker (punto 2.7)
#
# Todas: pago por uso (escalan solas, punto 2.6), cifradas con KMS
# y con recuperación a un punto en el tiempo (punto 4.6).
# ------------------------------------------------------------

resource "aws_dynamodb_table" "citas" {
  name         = "sanavi-citas-${var.iniciales}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id_cita"

  attribute {
    name = "id_cita"
    type = "S"
  }

  # DynamoDB Streams: avisa cada vez que se crea o cambia una cita
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.datos.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  tags = {
    Name = "sanavi-citas"
  }
}

resource "aws_dynamodb_table" "inventario" {
  name         = "sanavi-inventario-${var.iniciales}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id_item"

  attribute {
    name = "id_item"
    type = "S"
  }

  # DynamoDB Streams: avisa cada vez que cambia el stock
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.datos.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  tags = {
    Name = "sanavi-inventario"
  }
}

resource "aws_dynamodb_table" "copia_legado" {
  name         = "sanavi-copia-legado-${var.iniciales}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id_registro"

  attribute {
    name = "id_registro"
    type = "S"
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.datos.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  tags = {
    Name = "sanavi-copia-legado"
  }
}
