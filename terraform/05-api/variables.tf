# ------------------------------------------------------------
# Variables de la capa API Gateway y WAF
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

variable "rol_lambda" {
  description = "Rol IAM existente que usa el autorizador (en el Learner Lab: LabRole)"
  type        = string
  default     = "LabRole"
}

variable "runtime" {
  description = "Lenguaje del autorizador"
  type        = string
  default     = "python3.13"
}

# --- Se completan después de la fase del clúster ---
# El ALB público y Keycloak los crea Kubernetes. Cuando existan,
# se escriben sus direcciones en terraform.tfvars y se vuelve a aplicar.

variable "url_alb_publico" {
  description = "Dirección del ALB público (ej: http://k8s-xxxx.us-east-1.elb.amazonaws.com). Vacío = aún no existe"
  type        = string
  default     = ""
}

variable "url_keycloak" {
  description = "Dirección de Keycloak (ej: http://k8s-xxxx.us-east-1.elb.amazonaws.com/auth). Vacío = aún no existe"
  type        = string
  default     = ""
}

# --- Límite de tráfico (punto 3.5: protegerla de picos o abusos) ---
variable "limite_por_segundo" {
  description = "Solicitudes por segundo permitidas en promedio"
  type        = number
  default     = 50
}

variable "limite_rafaga" {
  description = "Solicitudes permitidas en un pico corto"
  type        = number
  default     = 100
}
