include {
    path = "${find_in_parent_folders(root.hcl)}"
}

terraform {
    source = "${dirname(find_in_parent_folders(root.hcl))}/../modules//dns-record"
}

dependency "dev_hosted_zone" {
    config_path = "${dirname(find_in_parent_folders("root.hcl"))}/dev/core-dev/us-east-1/foundation/route53-hosted-zone"
}

dependency "shared_hosted_zone" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/route53-hosted-zone"
}

locals {
    account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
}

inputs = {
    hosted_zone_id = dependency.shared_hosted_zone.outputs.hosted_zone_id
    hosted_zone_records = {
        (dependency.dev_hosted_zone.outputs.hosted_zone_domain_name) = {
            type = "NS"
            ttl = 300
            records = dependency.dev_hosted_zone.outputs.nameservers
        }
    }
}