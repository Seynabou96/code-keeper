variable "env" {
  description = "Environnement (prod, staging...)"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
  
}

variable "subnet_ids" {
  description = "IDs des subnets publics pour l'ALB"
  type        = list(string)
  
}

