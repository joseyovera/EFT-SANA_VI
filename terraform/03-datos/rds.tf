# ------------------------------------------------------------
# Las 2 bases RDS PostgreSQL de la propuesta (puntos 2.3 y 3.4)
#
#   1. Historia clínica
#   2. Facturación y Autenticación (aquí vivirá también la base de Keycloak)
#
# Cada una: cifrada con KMS, Multi-AZ, respaldos automáticos
# y contraseña guardada en Secrets Manager (nunca en el código).
# ------------------------------------------------------------

locals {
  # Configuración común a las dos bases
  rds_comun = {
    engine                 = "postgres"
    engine_version         = var.version_postgres
    instance_class         = var.clase_rds
    allocated_storage      = 20
    storage_type           = "gp2" # el Learner Lab solo permite gp2
    multi_az               = var.rds_multi_az
    db_subnet_group_name   = aws_db_subnet_group.datos.name
    vpc_security_group_ids = [aws_security_group.rds.id]
  }
}

# ---------- 1. Historia clínica ----------
resource "aws_db_instance" "historia_clinica" {
  identifier = "sanavi-historia-clinica-${var.iniciales}"
  db_name    = "historia_clinica"
  username   = var.usuario_rds

  # AWS genera la contraseña y la guarda en Secrets Manager (punto 4.5)
  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.datos.arn

  engine                 = local.rds_comun.engine
  engine_version         = local.rds_comun.engine_version
  instance_class         = local.rds_comun.instance_class
  allocated_storage      = local.rds_comun.allocated_storage
  storage_type           = local.rds_comun.storage_type
  multi_az               = local.rds_comun.multi_az
  db_subnet_group_name   = local.rds_comun.db_subnet_group_name
  vpc_security_group_ids = local.rds_comun.vpc_security_group_ids

  # Cifrado en reposo con la llave KMS de datos (punto 4.5)
  storage_encrypted = true
  kms_key_id        = aws_kms_key.datos.arn

  # Respaldos automáticos (punto 4.6: integridad)
  backup_retention_period = 1

  publicly_accessible = false # sin acceso desde internet (punto 4.3)
  monitoring_interval = 0     # el Learner Lab no permite Enhanced Monitoring
  skip_final_snapshot = true  # laboratorio: se puede borrar sin respaldo final
  deletion_protection = false

  tags = {
    Name = "sanavi-historia-clinica"
  }
}

# ---------- 2. Facturación y Autenticación ----------
resource "aws_db_instance" "facturacion" {
  identifier = "sanavi-facturacion-${var.iniciales}"
  db_name    = "facturacion"
  username   = var.usuario_rds

  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.datos.arn

  engine                 = local.rds_comun.engine
  engine_version         = local.rds_comun.engine_version
  instance_class         = local.rds_comun.instance_class
  allocated_storage      = local.rds_comun.allocated_storage
  storage_type           = local.rds_comun.storage_type
  multi_az               = local.rds_comun.multi_az
  db_subnet_group_name   = local.rds_comun.db_subnet_group_name
  vpc_security_group_ids = local.rds_comun.vpc_security_group_ids

  storage_encrypted = true
  kms_key_id        = aws_kms_key.datos.arn

  backup_retention_period = 1

  publicly_accessible = false
  monitoring_interval = 0
  skip_final_snapshot = true
  deletion_protection = false

  tags = {
    Name = "sanavi-facturacion-autenticacion"
  }
}
