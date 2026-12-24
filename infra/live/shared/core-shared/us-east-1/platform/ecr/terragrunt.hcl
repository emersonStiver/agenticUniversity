include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//ecr-module"
}

inputs = {
    repository_name = "erc-repo" 
}