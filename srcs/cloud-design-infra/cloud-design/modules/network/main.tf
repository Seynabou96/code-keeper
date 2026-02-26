locals {
  env = var.env
}

# creation de vpc 
resource "aws_vpc" "av" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cloud-design-vpc-${local.env}"
  }
}

# creation d'internet gateway pour le passerelle
resource "aws_internet_gateway" "aig" {
  vpc_id = aws_vpc.av.id

  tags = {
    Name = "cloud-design-igw-${local.env}"
  }
}

# creation de subnet public
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.av.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "cloud-design-public-subnet-${local.env}"
  }
}
# creation de subnet public2
resource "aws_subnet" "public2" {
  vpc_id                  = aws_vpc.av.id
  cidr_block              = var.public_subnet_cidr2
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = true

  tags = {
    Name = "cloud-design-public-subnet2-${local.env}"
  }
}
# creation de subnet private
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.av.id
  cidr_block        = var.private_subnet_cidr
  availability_zone = "${var.aws_region}a"

  tags = {
    Name = "cloud-design-private-subnet-${local.env}"
  }
}

resource "aws_subnet" "private2" {
  vpc_id            = aws_vpc.av.id
  cidr_block        = var.private_subnet_cidr2
  availability_zone = "${var.aws_region}b"

  tags = {
    Name = "cloud-design-private-subnet2-${local.env}"
  }
}

# creation de table de routage public 
resource "aws_route_table" "public_route" {
  vpc_id = aws_vpc.av.id

  tags = {
    Name = "cloud-design-route-public-${local.env}"
  }

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.aig.id
  }
}

# creation de route association 
resource "aws_route_table_association" "public_association" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public_route.id
}

resource "aws_route_table_association" "public2_association" {
    subnet_id      = aws_subnet.public2.id
    route_table_id = aws_route_table.public_route.id
  }


# creation de table de routage privee
resource "aws_route_table" "private_route" {
  vpc_id = aws_vpc.av.id

  tags = {
    Name = "cloud-design-route-private-${local.env}"
  }
}

# creation de route association 
resource "aws_route_table_association" "private_association" {
  route_table_id = aws_route_table.private_route.id
  subnet_id      = aws_subnet.private.id
}
resource "aws_route_table_association" "private2_association" {
  route_table_id = aws_route_table.private_route.id
  subnet_id      = aws_subnet.private2.id
}

# ========================== #
#        VPC ENDPOINTS       #
# ========================== #
resource "aws_security_group" "vpc_endpoints_sg" {
  name        = "vpc-endpoints-sg-${local.env}"
  description = "sg vpc endpoints for private communication with AWS services"
  vpc_id      = aws_vpc.av.id

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloud-design-vpc-endpoints-sg-${local.env}"
  }
}

# pour recuperfation d'image
resource "aws_vpc_endpoint" "ecr_api" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.api"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ecr-api-${local.env}"
  }
}

resource "aws_vpc_endpoint" "ecr_dkr" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ecr-dkr-${local.env}"
  }
}

# pour recuperer les logs
resource "aws_vpc_endpoint" "ecr_logs" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.logs"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-logs-${local.env}"
  }
}

resource "aws_vpc_endpoint" "ecr_s3" {
  vpc_id            = aws_vpc.av.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids = [
    aws_route_table.private_route.id,
    aws_route_table.public_route.id
  ]
  tags = {
    Name = "cloud-design-s3-${local.env}"
  }
}


# Connection SSM 
resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ssm-${local.env}"
  }
}

# 
resource "aws_vpc_endpoint" "ssmmessages" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ssmmessages-${local.env}"
  }
}

resource "aws_vpc_endpoint" "ec2messages" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ec2messages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ec2messages-${local.env}"
  }
}

# communication ecs et ec2

resource "aws_vpc_endpoint" "ecs" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ecs"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ecs-${local.env}"
  }
}

resource "aws_vpc_endpoint" "ecs_agent" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ecs-agent"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ecs-agent-${local.env}"
  }
}

# pour les metrics 
resource "aws_vpc_endpoint" "ecs_telemetry" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.ecs-telemetry"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-ecs-telemetry-${local.env}"
  }
}

# pour recuperer les secrets
resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.av.id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id, aws_subnet.private2.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vpc_endpoints_sg.id]

  tags = {
    Name = "cloud-design-secretsmanager-${local.env}"
  }
}
