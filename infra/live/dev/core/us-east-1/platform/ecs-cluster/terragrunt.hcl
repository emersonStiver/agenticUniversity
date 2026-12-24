include "root" {
    path = find_in_parent_folders("root.hcl")
}

locals {
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules/ecs-cluster-module"
}