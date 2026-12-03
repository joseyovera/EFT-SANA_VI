# ------------------------------------------------------------
# Capa 02 - Clúster EKS
# ------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.40"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Proyecto = "SanaVI"
      Capa     = "02-eks"
      Autor    = var.iniciales
    }
  }
}
