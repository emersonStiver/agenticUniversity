# ------------------------------------------------ ALB LISTENER ------------------------------------------------
resource "aws_lb_target_group" "this" {
  for_each         = var.exposed_on_alb ? var.targets : {}
  name             = each.value.name
  port             = each.value.port
  protocol         = each.value.protocol.key
  protocol_version = each.value.protocol.value
  vpc_id           = each.value.vpc_id
  target_type      = each.value.target_type
  health_check {
    enabled             = true
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    path                = "/actuator/health"
    protocol            = each.value.protocol.key
    port                = "traffic-port"
    matcher             = "200"
  }
}

resource "aws_lb_listener_rule" "this" {
  count        = var.exposed_on_alb ? 1 : 0
  listener_arn = var.listener_arn
  priority     = 100

  condition {
    path_pattern {
      values = var.path_pattern
    }
  }

  action {
    type = "forward"
    forward {
      dynamic "target_group" {
        for_each = var.targets
        content {
          arn    = aws_lb_target_group.this[target_group.key].arn
          weight = target_group.key == "main" ? 100 : 0
        }
      }
    }
  }

  # ECS blue/green shifts the weights during deployments;
  # without this, the next apply would revert them.
  lifecycle {
    ignore_changes = [action]
  }
}





# ------------------------------------------ ASSUME/POLICIES - ROLES FOR ECS TASK DEFINITION & ECS SERVICE  --------------------------------------

# --------------------------------------------------------------------------------------------------------------------------------
# ECS Service: Role to allow ECS Service to access ALB Listener Rules for deployment management
# ------------------------------------------------------------------------------------------------------------------------------------
data "aws_iam_policy_document" "ecs_infra_assume" {
  statement {
    actions = ["sts:assumeRole"]
    effect  = "Allow"
    principals {
      type        = "Service"
      identifiers = ["ecs.amazon.com"]
    }
  }
}

resource "aws_iam_role" "ecs_infra_lb" {
  name               = "alb-rule-access-role"
  description        = "Allow ECS Service to access ALB Listener Rules for deployment management"
  assume_role_policy = data.aws_iam_policy_document.alb-rule-access-role.json
}

resource "aws_iam_role_policy_attachment" "ecs_infra_lb" {
  role       = aws_iam_role.ecs_infra_lb.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonECSInfrastructureRolePolicyForLoadBalancers"
}

# ---------------------------------------------------------------------------
# Task Execution role: used by the ECS agent to pull the image, write logs and read secrets. 
# ---------------------------------------------------------------------------
data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "assume-policy" {
  statement {
    actions = ["sts:assumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
    condition {
      variable = "aws:SourceAccount"
      test     = "StringEquals"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

data "aws_iam_policy_document" "ecs-execution-policy-document" {

  statement {
    sid       = "EcrAuth"
    effect    = "Allow"
    actions   = ["ecr:GetAuthenticationToken"]
    resources = ["${var.ecr_repository_arn}"]
  }

  statement {
    sid       = "EcrPull"
    effect    = "Allow"
    actions   = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer", "ecr:BatchCheckLayerAvailability"]
    resources = ["${var.ecr_repository_arn}"]
  }

  statement {
    sid       = "Logs"
    effect    = "Allow"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.this.arn}"]
  }

}

resource "aws_cloudwatch_log_group" "this" {
  retention_in_days = 5
  name              = "task-definition-cloudwatch-group"
}

resource "aws_iam_role" "task-definitions-role" {
  name               = "TaskDefinitionRole"
  description        = "This role will contain the set of permissions used by the task definition to create the Virtual Machine"
  assume_role_policy = data.aws_iam_policy_document.assume-policy.json
}

resource "aws_iam_role_policy" "task-definition-inline-policy" {
  role   = aws_iam_role.task-definition-role.name
  policy = data.aws_iam_policy_document.ecs-execution-policy-document.json
}


# ---------------------------------------------------------------------------
# Task role: used by your Spring code to call AWS APIs.
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "ecs-task-execution-policy-document" {
  count = length(var.task_execution_policy_document_statements) > 0 ? 1 : 0
  dynamic "statement" {
    for_each = var.task_execution_policy_document_statements
    content {
      sid       = statement.value.sid
      effect    = statement.value.effect
      actions   = statement.value.actions
      resources = statement.value.resources
    }
  }
}

resource "aws_iam_role" "task-execution-role" {
  name               = "TaskExecutionRole"
  description        = "This role will contain the set of permissions used by the containers running in the Virtual Machine created by the task definition"
  assume_role_policy = data.aws_iam_policy_document.assume-policy.json
}

resource "aws_iam_role_policy" "task-execution-inline-policy" {
  role   = aws_iam_role.task-execution-role.name
  policy = data.aws_iam_policy_document.ecs-task-execution-policy-document.json
}



# --------------------------------------------------------------------------- ECS Task Definition ---------------------------------------------------------------------------
# Bootstrap revision: only exists so the service can be created.
# The app pipeline registers every real revision from the app repo's taskdef.json.
resource "aws_ecs_task_definition" "bootstrap-task-definition" { #definir los parametrs con los que se construira la virtual machine 
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu                = 256              # 1cpu
  memory             = 512              # 2gb
  family             = var.service_name #Usually the same service name is used for the image name
  execution_role_arn = aws_iam_role.task-definitions-role.arn
  task_role_arn      = aws_iam_role.task-execution-role.arn

  # definir los contenedores que se ejecutarán dentro de la virtual machine
  container_definitions = jsonencode([
    {
      name      = "${var.service_name}"
      image     = "public.ecr.aws/docker/library/busybox:stable"
      essential = true
      portMappings = [
        {
          name          = container_mappings.port_name
          containerPort = container_mappings.container_port
          protocol      = container_mappings.protocol
          appProtocol   = container_mappings.app_protocol
        }
      ]
    }
  ])

  lifecycle {
    ignore_changes = all
  }

}


# --------------------------------------------------------------------------- ECS Service  ---------------------------------------------------------------------------
resource "aws_security_group_rule" "from_callers" {
  for_each                 = toset(var.network_config.allowed_callers)
  security_group_id        = var.network_config.ecs_task_sg_id
  from_port                = var.container_mappings.container_port
  to_port                  = var.container_mappings.container_port
  protocol                 = "tcp"
  source_security_group_id = all_registered_sg_ids[each.key]
  type                     = "ingress"
}

resource "aws_security_group_rule" "alb-ingress" {
  count                    = var.exposed_on_alb ? 1 : 0
  description              = "Allow ALB to access ECS Task"
  security_group_id        = var.network_config.ecs_task_sg_id
  type                     = "ingress"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  source_security_group_id = var.network_config.alb_sg_id
}

resource "aws_ecs_service" "service-scheduler-for-task-definition" {
  depends_on          = [aws_ecs_task_definition.this]
  cluster             = var.cluster.cluster_id
  name                = var.service_name
  desired_count       = var.desired_count
  task_definition     = aws_ecs_task_definition.this.arn
  scheduling_strategy = "REPLICA"
  iam_role            = aws_iam_role.ecs_infra_lb.arn

  service_connect_configuration {
    enabled   = true
    namespace = var.cluster.service_connect_namespace_arn #this allows the task to talk to other services
    dynamic "service" {                                   #The dynamic block controls whether this specific ECS service receives traffic from other services (acts as a server) or only makes outbound calls to other services (acts as a client).
      for_each = var.public_service_connect ? [1] : []
      content {
        port_name      = container_mappings.port_name      # • References the name of a port mapping defined in your ECS Task Definition (portMappings). Service Connect uses this to know which container port to route incoming traffic to.
        discovery_name = var.service_name                  # • The name used to register this service in AWS Cloud Map so other services can talk to this service name
        client_alias {                                     #  Defines the exact DNS endpoint other services in the namespace will use to reach this service.
          port     = var.container_mappings.container_port #The port number other services will send requests to.
          dns_name = var.service_name                      #  The hostname other services will use in their requests (e.g., if service_name is "auth" and container_port is 8080, other services can simply send requests to http://auth:8080).
        }
      }
    }
  }

  network_configuration {
    subnets          = var.network_config.subnets
    assign_public_ip = var.network_config.assign_public_ip
    security_groups  = var.network_config.task_sg_id
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  deployment_controller {
    type = var.deployment_controller
  }

  dynamic "capacity_provider_strategy" {
    for_each = var.capacity_provider_strategy
    content {
      capacity_provider = capacity_provider_strategy.value.capacity_provider
      weight            = capacity_provider_strategy.value.weight
      base              = capacity_provider_strategy.value.base
    }
  }


  dynamic "load_balancer" {
    for_each = var.exposed_on_alb ? [1] : []
    content {
      container_name   = var.container_mappings.container_name
      container_port   = var.container_mappings.container_port
      target_group_arn = aws_lb_target_group.this["main"].arn
      dynamic "advanced_configuration" {
        for_each = var.deployment_config.deployment_type != "ROLLING" ? [1] : []
        content {
          alternate_target_group_arn = aws_lb_target_group.this["alternate"].arn
          production_listener_rule   = aws_lb_listener_rule.this[0].arn
          role_arn                   = aws_iam_role.ecs_infra_lb.arn
        }
      }
    }
  }
  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  deployment_configuration {
    strategy             = var.deployment_config.deployment_type
    bake_time_in_minutes = var.deployment_config.deployment_type != "ROLLING" ? bake_time_after_transition : null

    dynamic "canary_configuration" {
      for_each = var.deployment_config.deployment_type == "CANARY" ? [var.deployment_config] : []
      content {
        canary_percent              = canary_configuration.value.traffic_shift_percent
        canary_bake_time_in_minutes = canary_configuration.value.bake_time_during_transition
      }
    }

    dynamic "linear_configuration" {
      for_each = var.deployment_config.deployment_type == "LINEAR" ? [var.deployment_config] : []
      content {
        step_percent              = linear_configuration.value.traffic_shift_percent
        step_bake_time_in_minutes = linear_configuration.value.bake_time_during_transition
      }
    }
  }
}


locals {
  deploy_params = merge({
    cluster            = var.cluster.cluster_name
    service            = aws_ecs_service.service-scheduler-for-task-definition.name
    execution_role_arn = aws_iam_role.task-execution-role
    task_role_arn      = aws_iam_role.task-definitions-role
    log_group          = aws_cloudwatch_log_group.this.name
  }, var.db_secret_arn)
}

resource "aws_ssm_parameter" "deploy" {
  for_each = local.deploy_params
  name     = "/services/${var.service_name}/${each.key}"
  type     = "String"
  value    = each.value
}