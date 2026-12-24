include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${get_repo_root()}/infra/modules//route53-record"
}

dependency "cloudfront_entry" {
    config_path = "../cloudfront-edge"
}

locals {
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

inputs = {
  type = "ALIAS"
  ttl = 300  
  dns_records = {
    "app" = {
        type = "A"
        name = "app.${local.account_vars.account_name}.${local.env_vars.subdomain}.${local.common_vars.root_domain_name}"
        alias = {
            zone_id = "Z2FDTNDATAQYW2"
            name = dependency.cloudfront_entry.outputs.cloudfront_distribution_name
        }
    }
  }
}