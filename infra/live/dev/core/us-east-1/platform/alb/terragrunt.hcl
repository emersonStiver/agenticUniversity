include "root" {
    path = find_in_parent_folders("root.hcl")
}

locals {
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals 
}

dependency "certificate" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/certificate"
}

dependency "network_subnets" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/networking"
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//alb"
}

inputs = {
    vpc_id = dependency.network_subnets.outputs.vpc_id
    subnets = dependency.network_subnets.outputs.subnet_ids["private-app"]
    certificate_arn = dependency.certificate.outputs.certificate_arn
    subdomain_name = local.account_vars.subdomain_name
    alternative_domain_names = local.account_vars.alternative_subdomains
}

