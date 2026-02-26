variable "env" {
  type        = string
  description = "Deployment environment (e.g., dev, staging, prod)"
}


variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "ecs_cluster_name" {
  type        = string
  description = "Name of the ECS cluster"
}

variable "service_names" {
  type        = list(string)
  description = "List of ECS service names to monitor"
  # default = [
  #   "inventory-db-${var.env}",
  #   "inventory-app-${var.env}",
  #   "billing-db-${var.env}",
  #   "billing-app-${var.env}",
  #   "api-gateway-${var.env}",
  #   "rabbitmq-${var.env}"
  # ]
}

variable "log_group_api_gateway" {
  type        = string
  description = "Log group name for API Gateway"
}

variable "log_group_inventory_app" {
  type        = string
  description = "Log group name for Inventory App"
}

variable "log_group_billing_app" {
  type        = string
  description = "Log group name for Billing App"
}
