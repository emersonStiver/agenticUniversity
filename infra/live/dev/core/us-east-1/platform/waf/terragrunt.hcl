include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${get_repo_root()}/infra/modules//waf-module"
}

inputs = {
    web_acl_name = "web_application_filter"
}