variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "AWS REGION"
}

variable "env" {
  type        = string
  default     = "staging"
  description = "Environment name (e.g., staging, production)"
}

####### CIDR blocks for VPC and subnets
variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "VPC CIDR block"
}

variable "public_subnet_cidr" {
  type        = string
  default     = "10.0.1.0/24"
  description = "Public subnet CIDR block"
}

variable "public_subnet_cidr2" {
  type        = string
  default     = "10.0.3.0/24"
  description = "Public subnet CIDR block"
}

variable "private_subnet_cidr" {
  type        = string
  default     = "10.0.2.0/24"
  description = "Private subnet CIDR block"
}

variable "private_subnet_cidr2" {
  type        = string
  default     = "10.0.4.0/24"
  description = "Private subnet CIDR block"
}


# Images et secrets pour les applications et bases de données
variable "inventory_app_image" {
  type        = string
  description = "ECR image URI for inventory app"
}

variable "billing_app_image" {
  type        = string
  description = "ECR image URI for billing app"
}

variable "api_gateway_app_image" {
  type        = string
  description = "ECR image URI for api-gateway app"
}

variable "inventory_db_image" {
  type        = string
  description = "ECR image URI for inventory database"
}

variable "billing_db_image" {
  type        = string
  description = "ECR image URI for billing database"
}

variable "rabbitmq_image" {
  type        = string
  description = "ECR image URI for RabbitMQ"
}


