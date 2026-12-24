resource "aws_cloudwatch_log_group" "ecs_exec" {
  name              = "/ecs/my-cluster/exec"
  retention_in_days = 5
}

resource "aws_service_discovery_http_namespace" "this" {
  name        = "service-discovery"
  description = "Service Connect Namespace for the cluster"
}

#With an internal ALB:
#  bff-service ──► internal ALB ──► catalog task 1 / task 2

#With Service Connect:
#  bff-service task
#   ├─ app calls http://catalog-service:8080
#   └─ Envoy proxy (sidecar, inside the same task) ──► catalog task 1 / task 2

resource "aws_ecs_cluster" "this" {
  name = "my-cluster"
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
  configuration {
    execute_command_configuration {
      logging = "OVERRIDE"
      log_configuration {
        cloud_watch_log_group_name = aws_cloudwatch_log_group.ecs_exec.name
      }
    }
  }
  service_connect_defaults {
    namespace = aws_service_discovery_http_namespace.this.arn
  }
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name       = aws_ecs_cluster.this.name
  capacity_providers = ["FARGATE_SPOT"]
  default_capacity_provider_strategy {
    capacity_provider = "FARGATE_SPOT"
    weight            = 1
  }
}