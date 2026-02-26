
variable "env" {
  type        = string
  description = "Environment name (e.g., staging, production)"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "vpc_id" {
  type = string
}

variable "inventory_db_image" {
  type = string
}

variable "inventory_db_password_secret_arn" {
  type = string
}

variable "inventory_db_user_secret_arn" {
  type = string
}

variable "inventory_db_url_secret_arn" {
  type = string
}

# inventory-app
variable "inventory_app_image" {
  type = string
}

# billing-db
variable "billing_db_image" {
  type = string
}
variable "billing_db_url_secret_arn" {
  type = string
}
variable "billing_db_password_secret_arn" {
  type = string
}
variable "billing_db_user_secret_arn" {
  type = string
}

# billing-app
variable "billing_app_image" {
  type = string
}

# api-gateway
variable "api_gateway_image" {
  type = string
}

# rabbitmq
variable "rabbitmq_image" {
  type = string
}
variable "rabbitmq_user_secret_arn" {
  type = string
}
variable "rabbitmq_url_secret_arn" {
  type = string
}
variable "rabbitmq_password_secret_arn" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "target_group_arn" {
  type = string
}

variable "alb_security_group_id" {
  type        = string
  description = "Security group ID for the ALB"
  
}