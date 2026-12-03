# ------------------------------------------------------------
# Capa 03 - Datos de la propuesta SanaVI (puntos 2.3, 3.4, 4.5 y 4.6)
#
#   Llave KMS "datos" ── cifra todo lo de abajo
#   ├── RDS PostgreSQL · Historia clínica        (rds.tf)
#   ├── RDS PostgreSQL · Facturación y Autenticación
#   ├── DynamoDB · Citas, Inventario, Copia del legado (dynamodb.tf)
#   └── S3 · Reportes                              (s3.tf)
# ------------------------------------------------------------

# ---------- Leer las capas anteriores ----------
data "terraform_remote_state" "red" {
  backend = "local"
  config = {
    path = "../01-red/terraform.tfstate"
  }
}

data "terraform_remote_state" "eks" {
  backend = "local"
  config = {
    path = "../02-eks/terraform.tfstate"
  }
}

# Número de la cuenta AWS (para dar un nombre único al bucket S3)
data "aws_caller_identity" "actual" {}

# ---------- Llave KMS de los datos (punto 4.5: cifrado en reposo) ----------
resource "aws_kms_key" "datos" {
  description             = "Cifra las bases de datos, tablas y reportes de SanaVI"
  deletion_window_in_days = 7
  enable_key_rotation     = true
}

resource "aws_kms_alias" "datos" {
  name          = "alias/sanavi-datos-${var.iniciales}"
  target_key_id = aws_kms_key.datos.key_id
}

# ---------- Grupo de seguridad de las bases RDS ----------
# Es el "portero" de las bases: solo deja entrar conexiones
# PostgreSQL (puerto 5432) que vengan del clúster EKS.
resource "aws_security_group" "rds" {
  name        = "sanavi-rds-${var.iniciales}"
  description = "Permite PostgreSQL solo desde el cluster EKS"
  vpc_id      = data.terraform_remote_state.red.outputs.vpc_id

  ingress {
    description     = "PostgreSQL desde los nodos del cluster"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [data.terraform_remote_state.eks.outputs.grupo_seguridad_cluster]
  }

  egress {
    description = "Salida permitida"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "sanavi-rds-${var.iniciales}"
  }
}

# ---------- Grupo de subredes: dónde pueden vivir las bases ----------
# Solo en las subredes privadas de datos (sin salida a internet)
resource "aws_db_subnet_group" "datos" {
  name       = "sanavi-datos-${var.iniciales}"
  subnet_ids = data.terraform_remote_state.red.outputs.subredes_datos

  tags = {
    Name = "sanavi-datos-${var.iniciales}"
  }
}
