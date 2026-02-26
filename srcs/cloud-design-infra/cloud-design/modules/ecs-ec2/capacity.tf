# ami ecs optimized
data "aws_ami" "ecs" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-ecs-hvm-*-x86_64-ebs"]
  }
}

# ecs lauch template 
resource "aws_launch_template" "ecs" {
  name_prefix   = "ecs-${var.env}-"
  image_id      = data.aws_ami.ecs.id
  instance_type = var.instance_type

  iam_instance_profile {
    name = aws_iam_instance_profile.ecs_instance_profile.name
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    echo ECS_CLUSTER=${aws_ecs_cluster.ecs.name} >> /etc/ecs/ecs.config
  EOF
  )

  network_interfaces {
    security_groups             = [aws_security_group.sg.id]
    associate_public_ip_address = false
  }
}

# auto-scaling group
resource "aws_autoscaling_group" "ecs" {
  name                = "ecs-asg-${var.env}"
  min_size            = 0
  desired_capacity    = 0
  max_size            = 6
  vpc_zone_identifier = var.private_subnet_ids

  health_check_type         = "EC2"
  health_check_grace_period = 300

  # 🔧 AJOUT : Protection contre le scale-in (REQUIS pour managed termination protection)
  protect_from_scale_in = true

  launch_template {
    id      = aws_launch_template.ecs.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "ecs-node"
    propagate_at_launch = true
  }

  tag {
    key                 = "AmazonECSManaged"
    value               = true
    propagate_at_launch = true
  }

  # Let ECS manage the desired capacity via capacity provider
  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

# ================================================
# ECS Capacity Provider
# ================================================
resource "aws_ecs_capacity_provider" "ecs" {
  name = "cloud-design-capacity-provider-${var.env}"

  auto_scaling_group_provider {
    auto_scaling_group_arn         = aws_autoscaling_group.ecs.arn
    managed_termination_protection = "ENABLED"

    managed_scaling {
      maximum_scaling_step_size = 2
      minimum_scaling_step_size = 1
      status                    = "ENABLED"
      target_capacity           = 70
    }
  }
}