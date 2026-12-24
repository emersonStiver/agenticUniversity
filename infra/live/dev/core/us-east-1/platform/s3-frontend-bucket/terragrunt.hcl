include "root" {
    path = find_in_parent_folders("root.hcl")
}

locals {
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals 
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//s3-module"
}

inputs = {
    bucket_name = "${local.account_vars.account_id}-frontend-bucket" 
    tags = {
        "Account_id" = local.account_vars.account_id
        "Environment" = local.env_vars.environment
    }
}