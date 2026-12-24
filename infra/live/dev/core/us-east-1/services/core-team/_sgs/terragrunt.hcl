include "root" {
    path = find_in_parent_folders("root.hcl")
}

dependency "networking" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/networking"
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//sg-module"
}

inputs = {
    services = toset(["learning-service", "catalog-service", "enrollment-service", "bff-service", "grades-service"])
    vpc_id = dependency.networking.outputs.vpc_id
}