

############ Region ############

aws_region = "us-east-1"

############# NETWORK #############

vpc_cidr = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"
public_subnet_cidr2 = "10.0.2.0/24"
private_subnet_cidr = "10.0.3.0/24"
private_subnet_cidr2 = "10.0.4.0/24"


######### Images et secrets #########


inventory_app_image   = "208318251625.dkr.ecr.us-east-1.amazonaws.com/inventory-app:latest"
billing_app_image     = "208318251625.dkr.ecr.us-east-1.amazonaws.com/billing-app:latest"
api_gateway_app_image = "208318251625.dkr.ecr.us-east-1.amazonaws.com/api-gateway-app:latest"

inventory_db_image = "208318251625.dkr.ecr.us-east-1.amazonaws.com/inventory-database:latest"
billing_db_image   = "208318251625.dkr.ecr.us-east-1.amazonaws.com/billing-database:latest"
rabbitmq_image     = "208318251625.dkr.ecr.us-east-1.amazonaws.com/rabbitmq:latest"

