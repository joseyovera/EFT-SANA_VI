# ------------------------------------------------------------
# Salidas de la capa de red
# Las siguientes capas (EKS, datos) leen estos valores
# para saber en qué VPC y subredes crear sus recursos.
# ------------------------------------------------------------

output "vpc_id" {
  description = "ID de la VPC etnetjy"
  value       = aws_vpc.principal.id
}

output "vpc_cidr" {
  description = "Rango de IP de la VPC"
  value       = aws_vpc.principal.cidr_block
}

output "subredes_publicas" {
  description = "IDs de las subredes públicas (ALB y NAT)"
  value       = aws_subnet.publica[*].id
}

output "subredes_nodos" {
  description = "IDs de las subredes privadas de nodos EKS"
  value       = aws_subnet.nodos[*].id
}

output "subredes_datos" {
  description = "IDs de las subredes privadas de bases de datos"
  value       = aws_subnet.datos[*].id
}
