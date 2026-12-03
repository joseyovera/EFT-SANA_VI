# ------------------------------------------------------------
# Variables de la capa EKS
# ------------------------------------------------------------

variable "region" {
  description = "Región de AWS permitida en el Learner Lab"
  type        = string
  default     = "us-east-1"
}

variable "iniciales" {
  description = "Iniciales para nombrar los recursos (pauta EFT: etclusterxxxx)"
  type        = string
  default     = "jy"
}

variable "version_kubernetes" {
  description = "Versión de Kubernetes del clúster (compatible con tu kubectl 1.34)"
  type        = string
  default     = "1.34"
}

# --- Roles IAM ---
# En el Learner Lab NO se pueden crear roles: se usan los que ya existen.
# Mañana confirmamos los nombres exactos con el lab encendido.
variable "rol_cluster" {
  description = "Rol IAM existente que usa el plano de control de EKS"
  type        = string
  default     = "LabRole"
}

variable "rol_nodos" {
  description = "Rol IAM existente que usan los nodos (servidores EC2)"
  type        = string
  default     = "LabRole"
}

# --- Nodos (pauta EFT: t2.small, deseada 3, mínima 2, máxima 6) ---
variable "tipo_instancia" {
  description = "Tipo de servidor de los nodos (producción: t3.medium; laboratorio: t2.small)"
  type        = string
  default     = "t2.small"
}

variable "nodos_deseados" {
  description = "Cantidad de nodos con que parte el clúster"
  type        = number
  default     = 3
}

variable "nodos_minimo" {
  description = "Mínimo de nodos cuando hay poca demanda"
  type        = number
  default     = 2
}

variable "nodos_maximo" {
  description = "Máximo de nodos cuando hay mucha demanda"
  type        = number
  default     = 6
}

variable "cifrar_secrets" {
  description = "Cifrar los secrets de Kubernetes con una llave KMS (punto 4.5 de la propuesta)"
  type        = bool
  default     = true
}
