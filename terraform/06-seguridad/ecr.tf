# ------------------------------------------------------------
# Amazon ECR (punto 3.2 de la propuesta)
# "Las imágenes de los contenedores se guardan en Amazon ECR."
#
# Un repositorio por cada microservicio propio. Keycloak y Nginx
# usan sus imágenes oficiales públicas, por eso no necesitan uno.
# ------------------------------------------------------------

resource "aws_ecr_repository" "microservicios" {
  for_each = toset(var.repositorios_ecr)

  name                 = "sanavi/${each.value}"
  image_tag_mutability = "MUTABLE"
  force_delete         = true # laboratorio: permite borrarlo aunque tenga imágenes

  # Revisa vulnerabilidades de cada imagen al subirla
  image_scanning_configuration {
    scan_on_push = true
  }

  # Imágenes cifradas en reposo
  encryption_configuration {
    encryption_type = "AES256"
  }
}

# Guarda solo las 5 imágenes más recientes de cada microservicio
resource "aws_ecr_lifecycle_policy" "microservicios" {
  for_each = aws_ecr_repository.microservicios

  repository = each.value.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Conservar solo las 5 imagenes mas recientes"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 5
      }
      action = { type = "expire" }
    }]
  })
}
