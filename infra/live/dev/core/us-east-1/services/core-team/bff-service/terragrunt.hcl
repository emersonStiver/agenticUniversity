include "root" {
    path = find_in_parent_folders("root.hcl")
}

dependency "ecs_cluster" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/ecs-cluster"
}

dependency "networking" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/networking"
}

dependency "alb" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/alb"
}

dependency "db" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/databases"
}

dependency "sgs" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/services/_sgs"
}

locals {
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    region         = local.region_vars.region
    shared_account = local.env_vars.deployment_account_id
    this_account   = local.account_vars.account_id
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//ecs-service-&-task-def-module"
}

inputs = {
    #ALB variables
    path_pattern = ["api/*"]
    exposed_on_alb = true
    listener_arn = dependency.alb.outputs.listener_arn
    targets = {
        "main" = {
            name = "main"
            vpc_id = dependency.networking.outputs.vpc_id
            port = 8080
            weight = 100
        }
        "alternate" = {
            name = "alternate"
            vpc_id = dependency.networking.outputs.vpc_id
            port = 8080
            protocol = {key = "HTTP", value = "HTTP1"}
            target_type = "ip"
            weight = 0
        }
    }

    #ECS Service variables
    service_name   = "bff-service"
    cluster = {
        cluster_id = dependency.ecs_cluster.outputs.cluster_id
        cluster_name = dependency.ecs_cluster.outputs.cluster_name
        service_connect_namespace_arn = dependency.ecs_cluster.outputs.service_connect_namespace_arn
    }
    publish_service_connect = false
    desired_count = 0
    network_config = {
        subnets = dependency.networking.outputs.subnet_ids["private-app"]
        assign_public_ip = false
        ecs_task_sg_id = dependency.sgs.outputs.sg_ids["bff-service"]
        alb_sg_id = dependency.alb.outputs.alb_sg_id
        allowed_callers = []
    }
    all_registered_sg_ids = dependency.sgs.outputs.sg_ids
    db_secret_arn = dependency.db.outputs.db_secret_arn
    
    #ECS Task Definition variables
    task_execution_policy_document_statements = [
        {
            sid = "Secret"
            actions = ["secretsmanager:GetSecretValue"]
            resources = [dependency.db.outputs.db_secret_arn]
            #resources = ["arn:aws:secretsmanager:${local.region}:${local.this_account}:secret:${local.service_name}-??????"]
        }
    ]
    ecr_repository_arn   = "arn:aws:ecr:${local.region}:${local.env_vars.deployment_account_id}:repository/${local.service_name}"
    container_port = 8080
    container_mappings = {
        container_name = "bff-service"
        container_port = 8080
        port_name = "http"
        protocol = "tcp"
        app_protocol = "http"
    } 
}