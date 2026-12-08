# ------------------------------------------------------------
# Salidas de la capa de seguridad y operación
# ------------------------------------------------------------

output "bucket_auditoria" {
  description = "Bucket donde CloudTrail guarda los registros"
  value       = terraform_data.bucket_auditoria.output
}

output "guardduty_detector" {
  description = "ID del detector de GuardDuty"
  value       = aws_guardduty_detector.sanavi.id
}

output "repositorios_ecr" {
  description = "Dirección de cada repositorio de imágenes"
  value       = { for k, r in aws_ecr_repository.microservicios : k => r.repository_url }
}
