include "root" {
    path = find_in_parent_folders("root.hcl")
}

terraform {
    source = "${dirname(find_in_parent_folders("root.hcl"))}/../modules//db-module"
}

dependency "networking" {
    config_path = "${dirname(find_in_parent_folders("region.hcl"))}/foundation/networking"
}

inputs = {
   db_instance_identifier = "dev-db-instance"
   db_name  = "dev-db"
   db_engine = "MYSQL"
   db_engine_version = "8.0.0"
   db_instance_class = "db.t4.small"
   
   db_username = "devuser"
   db_password = "devpassword"

   db_storage_specs = {
    storage_type = "gp3"
    allocated_storage = 20
   }
   db_encrypted = {
    encrypted = true
   }

   db_sg_name = "dev-db-sg"

   db_primary_az = "us-east-1a"
   subnet_group = {
    name = "db-subnets"
    subnet_ids = dependency.networking.outputs.subnet_ids["private_db"]
   }
   multi_az = false
   backup_retention_period = 0
   db_port = "3306"
}