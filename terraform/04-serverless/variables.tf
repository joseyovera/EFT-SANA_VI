# ------------------------------------------------------------
# Variables de la capa serverless
# ------------------------------------------------------------

variable "region" {
  description = "Región de AWS permitida en el Learner Lab"
  type        = string
  default     = "us-east-1"
}

variable "iniciales" {
  description = "Iniciales para nombrar las funciones (pauta EFT: prefijo etfxnxxxx)"
  type        = string
  default     = "jy"
}

variable "rol_lambda" {
  description = "Rol IAM existente que usan las Lambdas (en el Learner Lab: LabRole)"
  type        = string
  default     = "LabRole"
}

variable "runtime" {
  description = "Lenguaje de las funciones (punto 3.3 de la propuesta: Python)"
  type        = string
  default     = "python3.13"
}

variable "correo_avisos" {
  description = "Correo que recibirá los avisos de SNS (en el lab reemplaza a los SMS)"
  type        = string
}
