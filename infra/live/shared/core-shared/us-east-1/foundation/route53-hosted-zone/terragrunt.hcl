include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//route53-hosted-zone-module"
}

locals {
    common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

inputs = {
    root_domain_name = local.account_vars.root_domain_name
}