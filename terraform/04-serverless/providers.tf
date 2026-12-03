# ------------------------------------------------------------
# Capa 04 - Serverless
# ------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.40"
    }
    # Empaqueta el código Python de cada Lambda en un .zip
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Proyecto = "SanaVI"
      Capa     = "04-serverless"
      Autor    = var.iniciales
    }
  }
}
