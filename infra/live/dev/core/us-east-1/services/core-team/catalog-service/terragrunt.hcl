include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = ""
}

inputs = {
    allowed_callers = ["bff-service"]
}