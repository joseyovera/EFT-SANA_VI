# ------------------------------------------------------------
# Salidas de la capa de datos
# Las usan las Lambdas (capa 04) y los microservicios (Kubernetes).
# ------------------------------------------------------------

output "kms_datos_arn" {
  description = "Llave KMS que cifra los datos"
  value       = aws_kms_key.datos.arn
}

output "rds_historia_clinica_endpoint" {
  description = "Dirección de la base de Historia clínica"
  value       = aws_db_instance.historia_clinica.address
}

output "rds_historia_clinica_secreto" {
  description = "Secreto en Secrets Manager con la contraseña de Historia clínica"
  value       = aws_db_instance.historia_clinica.master_user_secret[0].secret_arn
}

output "rds_facturacion_endpoint" {
  description = "Dirección de la base de Facturación y Autenticación"
  value       = aws_db_instance.facturacion.address
}

output "rds_facturacion_secreto" {
  description = "Secreto en Secrets Manager con la contraseña de Facturación"
  value       = aws_db_instance.facturacion.master_user_secret[0].secret_arn
}

output "tabla_citas" {
  description = "Tabla DynamoDB de citas"
  value       = aws_dynamodb_table.citas.name
}

output "tabla_citas_stream" {
  description = "Stream de la tabla de citas (activa la Lambda Notificar cita)"
  value       = aws_dynamodb_table.citas.stream_arn
}

output "tabla_inventario" {
  description = "Tabla DynamoDB de inventario"
  value       = aws_dynamodb_table.inventario.name
}

output "tabla_inventario_stream" {
  description = "Stream de la tabla de inventario (activa la Lambda Alerta de inventario)"
  value       = aws_dynamodb_table.inventario.stream_arn
}

output "tabla_copia_legado" {
  description = "Tabla DynamoDB con la copia del sistema legado"
  value       = aws_dynamodb_table.copia_legado.name
}

output "bucket_reportes" {
  description = "Bucket S3 de reportes"
  value       = terraform_data.bucket_reportes.output
}
