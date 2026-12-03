# ------------------------------------------------------------
# Variables de la capa de datos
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

# --- RDS PostgreSQL (puntos 2.3 y 3.4 de la propuesta) ---
variable "clase_rds" {
  description = "Tamaño de las instancias RDS (producción: db.t4g.medium; laboratorio: db.t4g.micro)"
  type        = string
  default     = "db.t4g.micro"
}

variable "version_postgres" {
  description = "Versión principal de PostgreSQL"
  type        = string
  default     = "16"
}

variable "rds_multi_az" {
  description = "Copia en espera en la otra zona (punto 2.7: RDS Multi-AZ)"
  type        = bool
  default     = true
}

variable "usuario_rds" {
  description = "Usuario administrador de las bases RDS (la contraseña la genera AWS y la guarda en Secrets Manager)"
  type        = string
  default     = "sanavi_admin"
}
