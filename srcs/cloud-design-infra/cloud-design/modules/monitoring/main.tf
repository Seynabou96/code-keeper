# ================================
# CloudWatch Alarms pour ECS
# ================================

# Alarm CPU élevé pour le cluster
resource "aws_cloudwatch_metric_alarm" "ecs_cpu_high" {
  alarm_name          = "ecs-cluster-cpu-high-${var.env}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "CPU utilization exceeded 80%"

  dimensions = {
    ClusterName = var.ecs_cluster_name
  }

  tags = {
    Name        = "ecs-cpu-high-alarm-${var.env}"
    Environment = var.env
  }
}

# Alarm Memory élevé pour le cluster
resource "aws_cloudwatch_metric_alarm" "ecs_memory_high" {
  alarm_name          = "ecs-cluster-memory-high-${var.env}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Memory utilization exceeded 80%"

  dimensions = {
    ClusterName = var.ecs_cluster_name
  }

  tags = {
    Name        = "ecs-memory-high-alarm-${var.env}"
    Environment = var.env
  }
}

# Alarms par service
resource "aws_cloudwatch_metric_alarm" "service_cpu_high" {
  for_each = toset(var.service_names)

  alarm_name          = "${each.value}-cpu-high-${var.env}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 75
  alarm_description   = "CPU high for ${each.value}"

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = "${each.value}-service-${var.env}"
  }

  tags = {
    Name    = "${each.value}-cpu-alarm-${var.env}"
    Service = each.value
  }
}

resource "aws_cloudwatch_metric_alarm" "service_memory_high" {
  for_each = toset(var.service_names)

  alarm_name          = "${each.value}-memory-high-${var.env}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 75
  alarm_description   = "Memory high for ${each.value}"

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = "${each.value}-service-${var.env}"
  }

  tags = {
    Name    = "${each.value}-memory-alarm-${var.env}"
    Service = each.value
  }
}

# ================================
# CloudWatch Dashboard
# ================================
resource "aws_cloudwatch_dashboard" "ecs_dashboard" {
  dashboard_name = "cloud-design-ecs-dashboard-${var.env}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# Cloud Design - ECS Monitoring Dashboard"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 12
        height = 6
        properties = {
          title  = "Cluster CPU Utilization"
          region = var.aws_region
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, { stat = "Average" }]
          ]
          period = 300
          view   = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 1
        width  = 12
        height = 6
        properties = {
          title  = "Cluster Memory Utilization"
          region = var.aws_region
          metrics = [
            ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, { stat = "Average" }]
          ]
          period = 300
          view   = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 7
        width  = 24
        height = 6
        properties = {
          title  = "Services CPU Utilization"
          region = var.aws_region
          metrics = [
            for name in var.service_names : ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", "${name}-service"]
          ]
          period = 300
          view   = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 13
        width  = 24
        height = 6
        properties = {
          title  = "Services Memory Utilization"
          region = var.aws_region
          metrics = [
            for name in var.service_names : ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", "${name}-service"]
          ]
          period = 300
          view   = "timeSeries"
        }
      },
      {
        type   = "log"
        x      = 0
        y      = 19
        width  = 12
        height = 6
        properties = {
          title  = "API Gateway Logs"
          region = var.aws_region
          query  = "SOURCE '/ecs/api-gateway' | fields @timestamp, @message | sort @timestamp desc | limit 50"
        }
      },
      {
        type   = "log"
        x      = 12
        y      = 19
        width  = 12
        height = 6
        properties = {
          title  = "Application Errors"
          region = var.aws_region
          query  = "SOURCE '/ecs/inventory-app' | SOURCE '/ecs/billing-app' | filter @message like /error|Error|ERROR/ | fields @timestamp, @message | sort @timestamp desc | limit 50"
        }
      }
    ]
  })
}

# ================================
# Log Metric Filters pour erreurs
# ================================
resource "aws_cloudwatch_log_metric_filter" "api_gateway_errors" {
  name           = "api-gateway-errors-${var.env}"
  log_group_name = var.log_group_api_gateway
  pattern        = "?ERROR ?error ?Error"

  metric_transformation {
    name      = "APIGatewayErrorCount"
    namespace = "CloudDesign/Application"
    value     = "1"
  }
}

resource "aws_cloudwatch_log_metric_filter" "inventory_app_errors" {
  name           = "inventory-app-errors-${var.env}"
  log_group_name = var.log_group_inventory_app
  pattern        = "?ERROR ?error ?Error"

  metric_transformation {
    name      = "InventoryAppErrorCount"
    namespace = "CloudDesign/Application"
    value     = "1"
  }
}

resource "aws_cloudwatch_log_metric_filter" "billing_app_errors" {
  name           = "billing-app-errors-${var.env}"
  log_group_name = var.log_group_billing_app
  pattern        = "?ERROR ?error ?Error"

  metric_transformation {
    name      = "BillingAppErrorCount"
    namespace = "CloudDesign/Application"
    value     = "1"
  }
}

# Alarm pour erreurs applicatives
resource "aws_cloudwatch_metric_alarm" "application_errors" {
  alarm_name          = "application-error-rate-${var.env}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "APIGatewayErrorCount"
  namespace           = "CloudDesign/Application"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "Application error rate exceeded threshold"

  tags = {
    Name = "application-errors-alarm-${var.env}"
  }
}