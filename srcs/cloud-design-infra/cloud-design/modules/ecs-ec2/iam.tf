# creation iam roles obligatoire (machine)
# 1. creation d'identite ecs
resource "aws_iam_role" "ecs_instance_role" {
  name = "ecs-instance-role-${var.env}"

  # 2. dire ec2 peut l'utiliser
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# 3. donner les droit a l'ecs
resource "aws_iam_role_policy_attachment" "ecs_instance_policy" {
  role       = aws_iam_role.ecs_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}

# SSM pour gerer ec2 a distance
resource "aws_iam_role_policy_attachment" "ecs_instance_ssm" {
  role       = aws_iam_role.ecs_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# cloudWatch 
data "aws_caller_identity" "current" {}

resource "aws_iam_role_policy" "ecs_instance_cwlogs" {
  name = "ecs_instance_cwlogs-${var.env}"
  role = aws_iam_role.ecs_instance_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow",
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogStreams"
      ],
      Resource = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/ecs/*"
    }]
  })
}

# lier le role a l'ec2
resource "aws_iam_instance_profile" "ecs_instance_profile" {
  name = "ecs-instance-profile-${var.env}"
  role = aws_iam_role.ecs_instance_role.name
}



# ============================
# ECS TASK EXECUTION ROLE
# ============================
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "ecs-task-execution-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "ecs-tasks.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

# Policy AWS officielle (OBLIGATOIRE)
resource "aws_iam_role_policy_attachment" "ecs_task_execution_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_task_role" {
  name = "ecs-task-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "ecs-tasks.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

# SSM exec
resource "aws_iam_role_policy" "ecs_task_role_ssm_exec" {
  name = "ecs-task-role-ssm-exec-${var.env}"
  role = aws_iam_role.ecs_task_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow",
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChanel",
      ],
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy" "ecs_task_execution_secrets" {
  name = "ecs-task-execution-secrets-${var.env}"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow",
      Action = [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret"
      ],
      Resource = [
        var.inventory_db_url_secret_arn,
        var.inventory_db_password_secret_arn,
        var.inventory_db_user_secret_arn,
        var.billing_db_url_secret_arn,
        var.billing_db_password_secret_arn,
        var.billing_db_user_secret_arn,
        var.rabbitmq_user_secret_arn,
        var.rabbitmq_password_secret_arn,
        var.rabbitmq_url_secret_arn
      ]
    }]
  })
}

resource "aws_iam_role_policy" "ecs_task_role_secrets" {
  name = "ecs-task-role-secrets-${var.env}"
  role = aws_iam_role.ecs_task_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Action = [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret"
      ],
      Resource = [
        var.inventory_db_url_secret_arn,
        var.inventory_db_password_secret_arn,
        var.inventory_db_user_secret_arn,
        var.billing_db_url_secret_arn,
        var.billing_db_password_secret_arn,
        var.billing_db_user_secret_arn,
        var.rabbitmq_user_secret_arn,
        var.rabbitmq_password_secret_arn,
        var.rabbitmq_url_secret_arn
      ]
    }]
  })
}
