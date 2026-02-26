locals {
  env = var.env
}

resource "aws_ecs_cluster" "ecs" {
  name = "cloud-design-cluster-${local.env}"
}

# Link capacity provider to cluster
resource "aws_ecs_cluster_capacity_providers" "ecs" {
  cluster_name = aws_ecs_cluster.ecs.name

  capacity_providers = [aws_ecs_capacity_provider.ecs.name]

  default_capacity_provider_strategy {
    base              = 1
    weight            = 100
    capacity_provider = aws_ecs_capacity_provider.ecs.name
  }
}
