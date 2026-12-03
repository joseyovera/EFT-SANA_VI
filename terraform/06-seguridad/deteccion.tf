# ------------------------------------------------------------
# Detección de amenazas (punto 4.7 de la propuesta)
#
#   GuardDuty    → "detecta comportamientos sospechosos en la cuenta"
#   Security Hub → "reúne todos los hallazgos de seguridad en un solo panel"
# ------------------------------------------------------------

# ---------- Amazon GuardDuty ----------
resource "aws_guardduty_detector" "sanavi" {
  enable = true

  # Revisa los hallazgos cada 15 minutos
  finding_publishing_frequency = "FIFTEEN_MINUTES"
}

# ---------- AWS Security Hub ----------
resource "aws_securityhub_account" "sanavi" {
  # Activa las buenas prácticas de seguridad de AWS como estándar
  enable_default_standards = true
}
