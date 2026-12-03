# ------------------------------------------------------------
# Variables de la capa de red
# Si algo cambia (por ejemplo la región), se cambia solo aquí.
# ------------------------------------------------------------

variable "region" {
  description = "Región de AWS permitida en el Learner Lab"
  type        = string
  default     = "us-east-1"
}

variable "iniciales" {
  description = "Iniciales para nombrar los recursos (pauta EFT: etnetxxxx)"
  type        = string
  default     = "jy"
}

variable "zonas" {
  description = "Las dos zonas de disponibilidad de la propuesta (punto 2.3)"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "cidr_vpc" {
  description = "Rango de direcciones IP de toda la VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# Una subred por zona en cada nivel: pública, nodos y bases de datos
variable "cidr_publicas" {
  description = "Subredes públicas: balanceadores (ALB) y NAT Gateway"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "cidr_nodos" {
  description = "Subredes privadas: nodos del clúster EKS"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "cidr_datos" {
  description = "Subredes privadas: bases de datos RDS"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}
