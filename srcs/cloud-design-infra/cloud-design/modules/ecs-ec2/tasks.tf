# Task definition pour l'inventory-DB
resource "aws_ecs_task_definition" "inventory_db" {
  family                   = "inventory-db-${local.env}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 256

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn
  volume {
    name = "inventory-db-data-${local.env}"
  }

  container_definitions = jsonencode([
    {
      name      = "inventory-db-${local.env}"
      image     = var.inventory_db_image
      essential = true
      portMappings = [{
        containerPort = 5432
        hostPort      = 5432
        protocol      = "tcp"
      }]
      mountPoint = [{
        sourceVolume  = "inventory-db-data-${local.env}"
        containerPath = "/var/lib/postgresql/data"
        readOnly      = false
      }]
      environment = [{
        name  = "POSTGRES_DB"
        value = "movies_db"
      }]
      secrets = [{
        name      = "POSTGRES_PASSWORD"
        valueFrom = var.inventory_db_password_secret_arn
        }, {
        name      = "POSTGRES_USER"
        valueFrom = var.inventory_db_user_secret_arn
      }]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/inventory-db-${local.env}"
          awslogs-region        = "${var.aws_region}"
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}

# Task definition pour inventory-app
resource "aws_ecs_task_definition" "inventory_app" {
  family                   = "inventory-app-${local.env}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 256

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name      = "inventory-app-${local.env}"
      image     = var.inventory_app_image
      essential = true
      portMappings = [{
        containerPort = 8080
        hostPort      = 8080
        protocol      = "tcp"
      }]
      secrets = [
        {
          name      = "INVENTORY_DB_URL"
          valueFrom = var.inventory_db_url_secret_arn
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/inventory-app-${local.env}"
          awslogs-region        = "${var.aws_region}"
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}

# Task definition pour billing-db
resource "aws_ecs_task_definition" "billing_db" {
  family                   = "billing-db-${local.env}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 256

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn

  volume {
    name = "billing-db-data-${local.env}"
  }

  container_definitions = jsonencode([
    {
      name      = "billing-db-${local.env}"
      image     = var.billing_db_image
      essential = true
      portMappings = [{
        containerPort = 5432
        hostPort      = 5432
        protocol      = "tcp"
      }]
      mountPoint = [{
        sourceVolume  = "billing-db-data-${local.env}"
        containerPath = "/var/lib/postgresql/data"
        readOnly      = false
      }]
      environment = [{
        name  = "POSTGRES_DB"
        value = "users_db"
      }]
      secrets = [
        {
          name      = "POSTGRES_PASSWORD"
          valueFrom = var.billing_db_password_secret_arn
        },
        {
          name      = "POSTGRES_USER"
          valueFrom = var.billing_db_user_secret_arn
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/billing-db"
          awslogs-region        = "${var.aws_region}"
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}

# Task definition pour billing-app
resource "aws_ecs_task_definition" "billing_app" {
  family                   = "billing-app-${local.env}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 256

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name      = "billing-app-${local.env}"
      image     = var.billing_app_image
      essential = true
      portMappings = [{
        containerPort = 8080
        hostPort      = 8080
        protocol      = "tcp"
      }]
      environment = [
        {
          name  = "RABBITMQ_QUEUE"
          value = "billing_queue"
        }
      ]
      secrets = [
        {
          name      = "BILLING_DB_URL"
          valueFrom = var.billing_db_url_secret_arn
        },
        {
          name      = "RABBITMQ_URL"
          valueFrom = var.rabbitmq_url_secret_arn
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/billing-app-${local.env}"
          awslogs-region        = "${var.aws_region}"
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}


resource "aws_ecs_task_definition" "api_gateway" {
  family                   = "api-gateway-${local.env}"
  requires_compatibilities = ["EC2"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 256

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn
  

  container_definitions = jsonencode([
    {
      name      = "api-gateway-${local.env}"
      image     = var.api_gateway_image
      essential = true

      portMappings = [
        {
          containerPort = 3000
          hostPort      = 3000
          protocol      = "tcp"
        }
      ]

      environment = [
        { name = "EXPOSED_PORT", value = "3000" },
        { name = "INVENTORY_API_URL", value = "http://inventory-app.cloud-design.local:8080" },
        { name = "RABBITMQ_QUEUE", value = "billing_queue" },
        { name = "RABBITMQ_HOST", value = "rabbitmq.cloud-design.local" }
      ]

      secrets = [
        {
          name      = "RABBITMQ_USER"
          valueFrom = var.rabbitmq_user_secret_arn
        },
        {
          name      = "RABBITMQ_PASSWORD"
          valueFrom = var.rabbitmq_password_secret_arn
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/api-gateway-${local.env}"
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}


# Task definition pour rabbitmq
resource "aws_ecs_task_definition" "rabbitmq" {
  family                   = "rabbitmq-${local.env}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 512

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn      = aws_iam_role.ecs_task_role.arn

  volume {
    name = "rabbitmq-data-${local.env}"
  }

  container_definitions = jsonencode([
    {
      name      = "rabbitmq"
      image     = var.rabbitmq_image
      essential = true
      portMappings = [
        {
          containerPort = 5672
          hostPort      = 5672
          protocol      = "tcp"
        },
        {
          containerPort = 15672
          hostPort      = 15672
          protocol      = "tcp"
        }
      ]
      mountPoint = [{
        sourceVolume  = "rabbitmq-data-${local.env}"
        containerPath = "/var/lib/rabbitmq"
        readOnly      = false
      }]
      secrets = [
        {
          name      = "RABBITMQ_USER"
          valueFrom = var.rabbitmq_user_secret_arn
        },
        {
          name      = "RABBITMQ_PASSWORD"
          valueFrom = var.rabbitmq_password_secret_arn
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = "/ecs/rabbitmq-${local.env}"
          awslogs-region        = "${var.aws_region}"
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}
