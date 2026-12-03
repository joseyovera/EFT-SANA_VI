# ------------------------------------------------------------
# Capa 01 - Red
# Le dice a Terraform que trabajaremos con AWS en la región us-east-1
# ------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  # Etiquetas que se ponen solas en TODOS los recursos de esta capa.
  # Sirven para identificar en la consola qué es parte del proyecto.
  default_tags {
    tags = {
      Proyecto = "SanaVI"
      Capa     = "01-red"
      Autor    = var.iniciales
    }
  }
}
