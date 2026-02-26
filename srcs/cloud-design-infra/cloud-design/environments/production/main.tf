########### PRODUCTION ENVIRONMENT ###########

locals {
  env = var.env
}




module "network" {
  source = "../../modules/network"
  env = "${local.env}"
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  public_subnet_cidr2 = var.public_subnet_cidr2
  private_subnet_cidr = var.private_subnet_cidr
  private_subnet_cidr2 = var.private_subnet_cidr2
  aws_region          = var.aws_region
}

# module "poc-nginx" {
#   source        = "../../modules/poc-nginx"
#   env           = "${local.env}"
#   instance_type = "t3.micro"
#   key_name      = "cloud-design-key"
#   subnet_id     = module.network.public_subnet_id
#   vpc_id        = module.network.vpc_id

#   tags = {
#     Environment = "${local.env}"
#     Project     = "cloud-design"
#   }
# }

module "ecs" {
  source = "../../modules/ecs-ec2"
  env = "${local.env}"

  # Spécifique au load balancer
  target_group_arn =  module.alb.target_group_arn
  alb_security_group_id = module.alb.ecs_security_group_id


  # Inventory DB
  inventory_db_image               = var.inventory_db_image
  inventory_db_url_secret_arn      = data.aws_secretsmanager_secret.inventory_db_url.arn
  inventory_db_password_secret_arn = data.aws_secretsmanager_secret.inventory_db_password.arn
  inventory_db_user_secret_arn     = data.aws_secretsmanager_secret.inventory_db_user.arn

  # Inventory App
  inventory_app_image = var.inventory_app_image

  # Billing DB
  billing_db_image               = var.billing_db_image
  billing_db_url_secret_arn      = data.aws_secretsmanager_secret.billing_db_url.arn
  billing_db_password_secret_arn = data.aws_secretsmanager_secret.billing_db_password.arn
  billing_db_user_secret_arn     = data.aws_secretsmanager_secret.billing_db_user.arn

  # Billing App
  billing_app_image = var.billing_app_image

  # API Gateway
  api_gateway_image = var.api_gateway_app_image

  # RabbitMQ
  rabbitmq_image               = var.rabbitmq_image
  rabbitmq_user_secret_arn     = data.aws_secretsmanager_secret.rabbitmq_user.arn
  rabbitmq_password_secret_arn = data.aws_secretsmanager_secret.rabbitmq_password.arn
  rabbitmq_url_secret_arn      = data.aws_secretsmanager_secret.rabbitmq_url_secret.arn

  instance_type      = "t3.small"
  private_subnet_ids = [module.network.private_subnet_id, module.network.private_subnet_id2]
  vpc_id             = module.network.vpc_id
}


module "monitoring" {
  source = "../../modules/monitoring"
  env = "${local.env}"
  aws_region       = var.aws_region
  ecs_cluster_name = module.ecs.cluster_name
  service_names = [
    "inventory-db-${local.env}",
    "inventory-app-${local.env}",
    "billing-db-${local.env}",
    "billing-app-${local.env}",
    "api-gateway-${local.env}",
    "rabbitmq-${local.env}"
  ]

  # Log groups (creates dependency on ECS module)
  log_group_api_gateway   = module.ecs.log_group_api_gateway
  log_group_inventory_app = module.ecs.log_group_inventory_app
  log_group_billing_app   = module.ecs.log_group_billing_app
}

module "alb" {
  source = "../../modules/alb"
  env = "${local.env}"
  vpc_id        = module.network.vpc_id
  subnet_ids     = [module.network.public_subnet_id, module.network.public_subnet_id2]


}