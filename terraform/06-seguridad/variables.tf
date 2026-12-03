# ------------------------------------------------------------
# Variables de la capa de seguridad y operación
# ------------------------------------------------------------

variable "region" {
  description = "Región de AWS permitida en el Learner Lab"
  type        = string
  default     = "us-east-1"
}

variable "iniciales" {
  description = "Iniciales para nombrar los recursos"
  type        = string
  default     = "jy"
}

variable "repositorios_ecr" {
  description = "Repositorios de imágenes: uno por cada microservicio propio (punto 3.2)"
  type        = list(string)
  default = [
    "pacientes",
    "citas",
    "inventario",
    "facturacion",
    "integracion",
    "sistema-legado", # el "sistema antiguo" simulado del laboratorio
  ]
}
