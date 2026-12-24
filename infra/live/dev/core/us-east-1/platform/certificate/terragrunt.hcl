include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//certificate_module"
}

dependency "route53_hosted_zone" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/route53-hosted-zone"
}

locals {
    common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

inputs = {
    tags = {
        "Project" = local.account_vars.account_name
        "Account" = local.account_vars.account_id
        "Region" = local.region_vars.region
    }
    domain_name = "${local.account_vars.account_name}.${local.env_vars.subdomain}.${local.common_vars.root_domain_name}"
    alternative_domains = "*.${local.account_vars.account_name}.${local.env_vars.subdomain}.${local.common_vars.root_domain_name}"
    hosted_zone_id = dependency.route53_hosted_zone.outputs.zone_id
}