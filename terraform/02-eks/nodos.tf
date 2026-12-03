# ------------------------------------------------------------
# Grupo de nodos del clúster (punto 2.6 de la propuesta)
#
# Pauta EFT: t2.small · deseada 3 · mínima 2 · máxima 6
# Los nodos quedan repartidos en las dos zonas de disponibilidad.
# ------------------------------------------------------------

resource "aws_eks_node_group" "nodos" {
  cluster_name    = aws_eks_cluster.principal.name
  node_group_name = "${local.nombre_cluster}-nodos"
  node_role_arn   = data.aws_iam_role.nodos.arn

  # Solo en las subredes PRIVADAS de nodos (una por zona)
  subnet_ids = data.terraform_remote_state.red.outputs.subredes_nodos

  instance_types = [var.tipo_instancia]
  capacity_type  = "ON_DEMAND"
  ami_type       = "AL2023_x86_64_STANDARD"
  disk_size      = 20

  scaling_config {
    desired_size = var.nodos_deseados
    min_size     = var.nodos_minimo
    max_size     = var.nodos_maximo
  }

  # Al actualizar, cambia de a un nodo por vez (los demás siguen atendiendo)
  update_config {
    max_unavailable = 1
  }

  labels = {
    proyecto = "sanavi"
  }

  tags = {
    Name = "${local.nombre_cluster}-nodo"
  }

  # El Cluster Autoscaler cambia la cantidad de nodos por su cuenta.
  # Esto evita que Terraform intente "devolverla" a 3 en cada apply.
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}
