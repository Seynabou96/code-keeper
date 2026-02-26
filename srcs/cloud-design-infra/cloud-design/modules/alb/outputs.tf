# Outputs
output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "target_group_arn" {
  value = aws_lb_target_group.api_gateway.arn
}

output "ecs_security_group_id" {
  value = aws_security_group.ecs_tasks_alb.id
}