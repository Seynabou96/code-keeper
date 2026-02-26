
variable "env" {
  type        = string
  description = "Environment name (e.g., staging, production)"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the vpc"
}

variable "public_subnet_cidr" {
    type        = string
    description = "CIDR public subnet"
}

variable "public_subnet_cidr2" {
  type        = string
  description = "CIDR public subnet 2"
}
variable "private_subnet_cidr" {
  type        = string
  description = "CIDR private subnet"
}

variable "private_subnet_cidr2" {
  type        = string
  description = "CIDR private subnet 2"
}
variable "aws_region" {
  type        = string
  description = "AWS region"
}

