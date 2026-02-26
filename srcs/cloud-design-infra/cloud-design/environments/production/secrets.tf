# Inventory DB secrets
data "aws_secretsmanager_secret" "inventory_db_url" {
  name = "cloud-design/inventory-db-url"
}

data "aws_secretsmanager_secret" "inventory_db_user" {
  name = "cloud-design/inventory-db-user"
}

data "aws_secretsmanager_secret" "inventory_db_password" {
  name = "cloud-design/inventory-db-password"
}

# Billing DB secrets
data "aws_secretsmanager_secret" "billing_db_url" {
  name = "cloud-design/billing-db-url"
}

data "aws_secretsmanager_secret" "billing_db_user" {
  name = "cloud-design/billing-db-user"
}

data "aws_secretsmanager_secret" "billing_db_password" {
  name = "cloud-design/billing-db-password"
}

# RabbitMQ secrets
data "aws_secretsmanager_secret" "rabbitmq_user" {
  name = "cloud-design/rabbitmq-user"
}

data "aws_secretsmanager_secret" "rabbitmq_password" {
  name = "cloud-design/rabbitmq-password"
}
data "aws_secretsmanager_secret" "rabbitmq_url_secret" {
  name = "cloud-design/rabbitmq-url"
}
