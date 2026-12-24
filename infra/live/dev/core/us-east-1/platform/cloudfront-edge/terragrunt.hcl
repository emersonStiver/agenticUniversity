include "root" {
    path = find_in_parent_folders("root.hcl")
}


dependency "hosted_zone" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/route53-hosted-zone"
}

dependency "certificate" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/certificate"
}

dependency "alb" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/alb"
}

dependency "s3-frontend-bucket" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/s3-frontend-bucket"
}

dependency "waf-rules" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/platform/waf"
}

locals {
    common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
    account_vars =  read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
    env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
    region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//edge"
}

inputs = {
   certificate_arn  = dependency.certificate.outputs.certificate_arn
   hosted_zone_id = dependency.hosted_zone.outputs.zone_id
   frontend_bucket_id = dependency.s3-frontend-bucket.outputs.bucket_id
   alb_dns_name = dependency.alb.outputs.alb_dns_name
   alb_arn = dependency.alb.outputs.alb_arn
   vpc_origin = dependency.alb.outputs.vpc_origin

   subdomain_name = "app.${local.account_vars.account_name}.${local.env_vars.subdomain}.${local.common_vars.root_domain_name}"
   #web_acl_id = dependency.waf-rules.outputs.web_acl_id

   custom_tags = {
    "Environment" = local.env_vars.environment
    "Account" = local.account_vars.account_name
    "Region" = local.region_vars.region
   }
}