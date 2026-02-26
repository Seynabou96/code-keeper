# SG pour ec2 ecs 
# security-group 
resource "aws_security_group" "sg" {
  name        = "ecs-instance-sg-${local.env}"
  description = "Allow internal communication"
  vpc_id      = var.vpc_id

  ingress {
    from_port = 0
    to_port   = 0
    protocol  = "-1"
    self      = true
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# SG pour tasks ecs
resource "aws_security_group" "ecs_tasks_sg" {
  name        = "ecs-task-sg-${local.env}"
  description = "Allow internal traffic for ecs tasks"
  vpc_id      = var.vpc_id

  # http 8080 pour inventory-app et billing-app
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # http 3000 pour api-gateway-app
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # port 5432 pour inventory-database et billing-database
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # port 5672 pour rabbitmq
  ingress {
    from_port   = 5672
    to_port     = 5672
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # port 15672 pour rabbitmq management
  ingress {
    from_port   = 15672
    to_port     = 15672
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "ecs-tasks-sg-${local.env}"
  }
}