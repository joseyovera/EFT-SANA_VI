# ------------------------------------------------------------
# Capa 01 - Red de la propuesta SanaVI
#
#   VPC etnetjy
#   ├── Zona 1 (us-east-1a)            ├── Zona 2 (us-east-1b)
#   │   ├── Subred pública  + NAT      │   ├── Subred pública  + NAT
#   │   ├── Subred privada · nodos     │   ├── Subred privada · nodos
#   │   └── Subred privada · datos     │   └── Subred privada · datos
#   └── Internet Gateway (puerta de la VPC hacia internet)
# ------------------------------------------------------------

locals {
  nombre_red     = "etnet${var.iniciales}"     # etnetjy
  nombre_cluster = "etcluster${var.iniciales}" # etclusterjy (lo usan las etiquetas de EKS)
}

# ---------- La VPC: la red privada del proyecto ----------
resource "aws_vpc" "principal" {
  cidr_block           = var.cidr_vpc
  enable_dns_support   = true
  enable_dns_hostnames = true # EKS lo necesita para que los nodos se registren

  tags = {
    Name = local.nombre_red
  }
}

# ---------- Internet Gateway: la puerta de la VPC hacia internet ----------
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Name = "${local.nombre_red}-igw"
  }
}

# ---------- Subredes públicas: ALB y NAT Gateway ----------
resource "aws_subnet" "publica" {
  count = length(var.zonas)

  vpc_id                  = aws_vpc.principal.id
  cidr_block              = var.cidr_publicas[count.index]
  availability_zone       = var.zonas[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.nombre_red}-publica-${count.index + 1}"
    # Etiquetas que usa Kubernetes para saber dónde crear el ALB público
    "kubernetes.io/role/elb"                        = "1"
    "kubernetes.io/cluster/${local.nombre_cluster}" = "shared"
  }
}

# ---------- Subredes privadas: nodos del clúster ----------
resource "aws_subnet" "nodos" {
  count = length(var.zonas)

  vpc_id            = aws_vpc.principal.id
  cidr_block        = var.cidr_nodos[count.index]
  availability_zone = var.zonas[count.index]

  tags = {
    Name = "${local.nombre_red}-nodos-${count.index + 1}"
    # Etiquetas que usa Kubernetes para saber dónde crear el ALB interno
    "kubernetes.io/role/internal-elb"               = "1"
    "kubernetes.io/cluster/${local.nombre_cluster}" = "shared"
  }
}

# ---------- Subredes privadas: bases de datos ----------
resource "aws_subnet" "datos" {
  count = length(var.zonas)

  vpc_id            = aws_vpc.principal.id
  cidr_block        = var.cidr_datos[count.index]
  availability_zone = var.zonas[count.index]

  tags = {
    Name = "${local.nombre_red}-datos-${count.index + 1}"
  }
}

# ---------- NAT Gateway: uno por zona (propuesta: 2 NAT) ----------
# Permite que los nodos SALGAN a internet (descargar imágenes),
# pero nadie de afuera puede ENTRAR por aquí.
resource "aws_eip" "nat" {
  count  = length(var.zonas)
  domain = "vpc"

  tags = {
    Name = "${local.nombre_red}-eip-nat-${count.index + 1}"
  }
}

resource "aws_nat_gateway" "nat" {
  count = length(var.zonas)

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.publica[count.index].id

  tags = {
    Name = "${local.nombre_red}-nat-${count.index + 1}"
  }

  depends_on = [aws_internet_gateway.igw]
}

# ---------- Tablas de rutas: el "GPS" de cada subred ----------

# Públicas: todo lo que va a internet sale por el Internet Gateway
resource "aws_route_table" "publica" {
  vpc_id = aws_vpc.principal.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${local.nombre_red}-rt-publica"
  }
}

resource "aws_route_table_association" "publica" {
  count          = length(var.zonas)
  subnet_id      = aws_subnet.publica[count.index].id
  route_table_id = aws_route_table.publica.id
}

# Nodos: salen a internet por el NAT de su propia zona
resource "aws_route_table" "nodos" {
  count  = length(var.zonas)
  vpc_id = aws_vpc.principal.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat[count.index].id
  }

  tags = {
    Name = "${local.nombre_red}-rt-nodos-${count.index + 1}"
  }
}

resource "aws_route_table_association" "nodos" {
  count          = length(var.zonas)
  subnet_id      = aws_subnet.nodos[count.index].id
  route_table_id = aws_route_table.nodos[count.index].id
}

# Datos: SIN salida a internet (punto 4.3: bases sin acceso desde internet)
resource "aws_route_table" "datos" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Name = "${local.nombre_red}-rt-datos"
  }
}

resource "aws_route_table_association" "datos" {
  count          = length(var.zonas)
  subnet_id      = aws_subnet.datos[count.index].id
  route_table_id = aws_route_table.datos.id
}
