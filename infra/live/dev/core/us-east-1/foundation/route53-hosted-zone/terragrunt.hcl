include "root" {
    path = find_in_parent_folders("root.hcl") #-> we will inject the code defined in root.hcl
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//route53-hosted-zone-module"
}

locals {
    account_vars =  read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

inputs = {
   root_domain_name  = "${local.account_vars.account_name}.${local.env_vars.subdomain}.${local.common_vars.root_domain_name}"
}


