variable "env" {
  type        = string
  description = "Environment name (e.g., staging, production)"
}

variable "instance_type" {
  description = "Type d'instance"
  type        = string
  default     = "t3.micro"
}

variable "subnet_id" {
  description = "Subnet ou lancer l'instance"
  type        = string
}

variable "vpc_id" {
  description = "vpc id"
  type        = string
}

variable "key_name" {
  description = "Key name (optionnel)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags commune"
  type        = map(string)
  default     = {}
}

variable "role" {
  description = "role du nginx(edge ou internal)"
  type        = string
  default     = "reverse-proxy"
}