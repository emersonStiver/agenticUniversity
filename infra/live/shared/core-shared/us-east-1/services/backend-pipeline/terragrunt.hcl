include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//app-codepipeline-module}"
}

dependency "ecr" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/ecr"
}

locals {
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

inputs = {
    pipeline_name = "backend-pipeline"
    ecr_arn = dependency.ecr.outputs.ecr_arn
    project = local.env_vars.project
    environment = local.env_vars.environment
    region = local.region_vars.region
}