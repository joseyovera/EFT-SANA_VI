# ------------------------------------------------------------
# Capa 02 - Clúster EKS etclusterjy (punto 2.3 de la propuesta)
#
#   Plano de control (lo administra AWS)
#        │
#        └── Grupo de nodos: 3 x t2.small en las subredes privadas de nodos
#            (Cluster Autoscaler: mínimo 2, máximo 6)
# ------------------------------------------------------------

locals {
  nombre_cluster = "etcluster${var.iniciales}" # etclusterjy
}

# ---------- Leer lo que creó la capa 01-red ----------
# Así esta capa sabe en qué VPC y subredes trabajar,
# sin copiar los IDs a mano.
data "terraform_remote_state" "red" {
  backend = "local"

  config = {
    path = "../01-red/terraform.tfstate"
  }
}

# ---------- Roles IAM que ya existen en el Learner Lab ----------
data "aws_iam_role" "cluster" {
  name = var.rol_cluster
}

data "aws_iam_role" "nodos" {
  name = var.rol_nodos
}

# ---------- Llave KMS para cifrar los secrets de Kubernetes (punto 4.5) ----------
resource "aws_kms_key" "eks" {
  count = var.cifrar_secrets ? 1 : 0

  description             = "Cifra los secrets del clúster ${local.nombre_cluster}"
  deletion_window_in_days = 7
  enable_key_rotation     = true
}

resource "aws_kms_alias" "eks" {
  count = var.cifrar_secrets ? 1 : 0

  name          = "alias/${local.nombre_cluster}-secrets"
  target_key_id = aws_kms_key.eks[0].key_id
}

# ---------- El clúster EKS ----------
resource "aws_eks_cluster" "principal" {
  name     = local.nombre_cluster
  version  = var.version_kubernetes
  role_arn = data.aws_iam_role.cluster.arn

  vpc_config {
    # El plano de control se conecta a las subredes de nodos (privadas)
    # y a las públicas (donde vive el ALB público).
    subnet_ids = concat(
      data.terraform_remote_state.red.outputs.subredes_nodos,
      data.terraform_remote_state.red.outputs.subredes_publicas
    )
    endpoint_private_access = true # los nodos hablan con el clúster por dentro de la VPC
    endpoint_public_access  = true # tu PC puede usar kubectl desde internet
  }

  # Quien crea el clúster (tu usuario del lab) queda como administrador
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  # Registros de auditoría del clúster hacia CloudWatch (puntos 3.7 y 4.6)
  enabled_cluster_log_types = ["api", "audit", "authenticator"]

  # Cifrado de los secrets de Kubernetes con KMS (punto 4.5)
  dynamic "encryption_config" {
    for_each = var.cifrar_secrets ? [1] : []
    content {
      resources = ["secrets"]
      provider {
        key_arn = aws_kms_key.eks[0].arn
      }
    }
  }

  tags = {
    Name = local.nombre_cluster
  }
}

# ---------- Complementos básicos que necesita todo clúster ----------
# vpc-cni:    da una IP de la VPC a cada pod
# kube-proxy: dirige el tráfico entre servicios
# coredns:    el "directorio telefónico" interno (nombres → IP)
resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.principal.name
  addon_name   = "vpc-cni"
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.principal.name
  addon_name   = "kube-proxy"
}

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.principal.name
  addon_name   = "coredns"

  # CoreDNS corre en los nodos, así que espera a que existan
  depends_on = [aws_eks_node_group.nodos]
}
