# ------------------------------------------------------------
# Salidas de la capa EKS
# ------------------------------------------------------------

output "nombre_cluster" {
  description = "Nombre del clúster"
  value       = aws_eks_cluster.principal.name
}

output "endpoint_cluster" {
  description = "Dirección del plano de control de Kubernetes"
  value       = aws_eks_cluster.principal.endpoint
}

output "grupo_seguridad_cluster" {
  description = "Grupo de seguridad que EKS creó para el clúster y los nodos"
  value       = aws_eks_cluster.principal.vpc_config[0].cluster_security_group_id
}

output "comando_kubectl" {
  description = "Comando para conectar kubectl con el clúster"
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${aws_eks_cluster.principal.name}"
}
