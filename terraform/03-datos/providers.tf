# ------------------------------------------------------------
# Capa 03 - Datos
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
      Capa     = "03-datos"
      Autor    = var.iniciales
    }
  }
}
