resource "aws_ecs_service" "inventory_db" {
  name            = "inventory-db-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.inventory_db.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.ecs_tasks_sg.id]
  }

  service_registries {
    registry_arn = aws_service_discovery_service.inventory_db.arn
  }
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = true
}

resource "aws_service_discovery_private_dns_namespace" "ecs" {
  name        = "cloud-design.local"
  description = "Private DNS namespace for ecs services"
  vpc         = var.vpc_id
}

resource "aws_service_discovery_service" "inventory_db" {
  name = "inventory-db"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }
}

# inventory-app service
resource "aws_ecs_service" "inventory_app" {
  name            = "inventory-app-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.inventory_app.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.ecs_tasks_sg.id]
  }

  service_registries {
    registry_arn = aws_service_discovery_service.inventory_app.arn
  }

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = true

      # AJOUT : Attendre qu'inventory-db soit démarré
  depends_on = [
    aws_ecs_service.inventory_db
  ]
}

resource "aws_service_discovery_service" "inventory_app" {
  name = "inventory-app"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }

}

# billing-db service
resource "aws_ecs_service" "billing_db" {
  name            = "billing-db-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.billing_db.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.ecs_tasks_sg.id]
  }

  service_registries {
    registry_arn = aws_service_discovery_service.billing_db.arn
  }

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = true
}

resource "aws_service_discovery_service" "billing_db" {
  name = "billing-db"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }
}

# billing-app service
resource "aws_ecs_service" "billing_app" {
  name            = "billing-app-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.billing_app.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.ecs_tasks_sg.id]
  }

  service_registries {
    registry_arn = aws_service_discovery_service.billing_app.arn
  }


  depends_on = [ aws_ecs_service.billing_db, aws_ecs_service.rabbitmq ]
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = true
}

resource "aws_service_discovery_service" "billing_app" {
  name = "billing-app"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }
}

# api-gateway service
resource "aws_ecs_service" "api_gateway" {
  name            = "api-gateway-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.api_gateway.arn
  desired_count   = 1
  launch_type     = "EC2"

  # capacity_provider_strategy {
  #   capacity_provider = aws_ecs_capacity_provider.ecs.name
  #   weight            = 100
  #   base              = 1
  # }

  # # Spécifique au poc nginx
  # network_configuration {
  #   subnets         = var.private_subnet_ids
  #   security_groups = [aws_security_group.ecs_tasks_sg.id]
  # }

  # Spécifique au load balancer
  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "api-gateway-${local.env}"
    container_port   = 3000
  }
  
  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [
      aws_security_group.ecs_tasks_sg.id,
      var.alb_security_group_id
      
    ]
    assign_public_ip = false
  }

  
  service_registries {
    registry_arn = aws_service_discovery_service.api_gateway.arn
  }

  deployment_minimum_healthy_percent = 50
  deployment_maximum_percent         = 200
  enable_execute_command             = true

  depends_on = [
    aws_ecs_cluster_capacity_providers.ecs,
    aws_ecs_service.inventory_app,
    aws_ecs_service.billing_app
  ]
   ordered_placement_strategy {
    type  = "spread"
    field = "attribute:ecs.availability-zone"
  }
  
  ordered_placement_strategy {
    type  = "spread"
    field = "instanceId"
  }
  
  tags = {
    Name = "api-gateway-service-${local.env}"
  }
}

resource "aws_service_discovery_service" "api_gateway" {
  name = "api-gateway"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }
}

# rabbitmq service
resource "aws_ecs_service" "rabbitmq" {
  name            = "rabbitmq-service-${local.env}"
  cluster         = aws_ecs_cluster.ecs.id
  task_definition = aws_ecs_task_definition.rabbitmq.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.ecs_tasks_sg.id]
  }

  service_registries {
    registry_arn = aws_service_discovery_service.rabbitmq.arn
  }

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = true
}

resource "aws_service_discovery_service" "rabbitmq" {
  name = "rabbitmq"
  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.ecs.id

    dns_records {
      type = "A"
      ttl  = 10
    }
    routing_policy = "MULTIVALUE"
  }
}