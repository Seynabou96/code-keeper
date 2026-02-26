resource "aws_cloudwatch_log_group" "inventory_db" {
  name              = "/ecs/inventory-db-${local.env}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "inventory_app" {
  name              = "/ecs/inventory-app-${local.env}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "billing_db" {
  name              = "/ecs/billing-db-${local.env}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "billing_app" {
  name              = "/ecs/billing-app-${local.env}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "api_gateway" {
  name              = "/ecs/api-gateway-${local.env}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "rabbitmq" {
  name              = "/ecs/rabbitmq-${local.env}"
  retention_in_days = 7
}
