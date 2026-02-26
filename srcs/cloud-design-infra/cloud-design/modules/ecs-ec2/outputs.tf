output "cluster_name" {
  value = aws_ecs_cluster.ecs.name
}
output "ecs_cluster_arn" {
  value = aws_ecs_cluster.ecs.arn
}

output "inventory_app_service_name" {
  value = aws_ecs_service.inventory_app.name
}

output "billing_app_service_name" {
  value = aws_ecs_service.billing_app.name
}

output "api_gateway_service_name" {
  value = aws_ecs_service.api_gateway.name
}

# Log group names for monitoring module
output "log_group_api_gateway" {
  value = aws_cloudwatch_log_group.api_gateway.name
}

output "log_group_inventory_app" {
  value = aws_cloudwatch_log_group.inventory_app.name
}

output "log_group_billing_app" {
  value = aws_cloudwatch_log_group.billing_app.name
}
