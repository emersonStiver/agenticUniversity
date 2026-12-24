# ---------------------------------------------------------------------------- 
# ECS Service Task Module Variables
# --------------------------------------------------------------------------
variable "task_execution_policy_document_statements" {
  type = set(object({
    sid       = string
    effect    = string
    actions   = list(string)
    resources = list(string)
  }))
  description = "The policy document statements for the task execution role"
  default     = []
}

variable "ecr_repository_arn" {
  type = string
}

variable "container_mappings" {
  type = object({
    container_name = string
    container_port = number
    port_name      = string
    protocol       = string
    app_protocol   = string
  })
}

# ---------------------------------------------------------------------------- 
# ECS Service Variables 
# --------------------------------------------------------------------------
variable "service_name" {
  type        = string
  description = "The name of the ECS service"
}

variable "cluster" {
  type = object({
    cluster_id                    = string
    cluster_name                  = string
    service_connect_namespace_arn = string
  })
}

variable "db_secret_arn" {
  type = string
}

variable "ecs_task_sg_id" {
  type = string
}

variable "alb_sg_id" {
  type = optional(string)
}

variable "public_service_connect" {
  type = bool
  #determines if the service will be able to receives traffic from other services registered in the namespace
}

variable "desired_count" {
  type        = number
  description = "The desired number of replicas we want to keep up and running"
}

variable "network_config" {
  type = object({
    subnets          = list(string)
    alb_sg_id        = optional(string)
    egress_sg        = list(string)
    assign_public_ip = optional(bool, false)
  })
}

variable "capacity_provider_strategy" {
  type = list(object({
    capacity_provider = string
    weight            = optional(number)
    base              = optional(number, 0)
  }))
  description = "capacity providers available to deploy tasks in"
  validation {
    condition     = length(var.capacity_provider_strategy) > 0
    error_message = "At least one capacity provider must be specified"
  }
}

variable "deployment_controller" {
  type    = string
  default = "ECS"
  validation {
    condition     = contains(["ECS", "EXTERNAL", "CODE_DEPLOY"], var.deployment_controller)
    error_message = "deployment controller must be either ecs, external or code_deploy"
  }
}


variable "deployment_config" {
  type = object({
    deployment_type             = string
    traffic_shift_percent       = optional(number)
    bake_time_during_transition = optional(number)
    bake_time_after_transition  = number
  })
  validation {
    condition     = contains(["CANARY", "BLUE_GREEN", "LINEAR", "ROLLING"], var.deployment_config.deployment_type)
    error_message = "The deployment type has to be either 'CANARY', 'BLUE_GREEN', 'LINEAR', or 'ROLLING'"
  }
}



# ------------------------------------------------ ALB LISTENER ------------------------------------------------
variable "exposed_on_alb" {
  type        = bool
  description = "Determines if the service will be exposed to the ALB"
}

variable "path_pattern" {
  type        = set(string)
  description = "A set of path patterns that the listener rule will match"
}

variable "listener_arn" {
  type        = string
  description = "The ARN of the listener open for the ALB"
}

variable "targets" {
  description = "A map of target groups with their respective attributes"
  type = map(object({
    name        = string
    vpc_id      = string
    port        = number
    protocol    = object({ key = string, value = string })
    target_type = string
    weight      = optional(number, 100)
  }))
  validation {
    condition = alltrue(
      [
        for t in values(var.targets) : t.weight >= 0 && t.weight <= 100
      ]
    )
    error_message = "All target weights must be between 0 and 100"
  }
  validation {
    condition     = alltrue([for t in values(var.targets) : length(t.path_pattern) > 0])
    error_message = "Each target group must have at least one path pattern"
  }
  validation {
    condition     = sum([for t in values(var.targets) : t.weight]) == 100
    error_message = "The sum of all target weights must be equals to 100"
  }
}

