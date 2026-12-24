variable "subnet_group" {
  type = object({
    name       = string
    subnet_ids = set(string)
  })
  description = "List of subnets where RDS can place instances"
}

variable "db_name" {
  description = "The name of the database"
  type        = string
}

variable "db_engine" {
  description = "The database engine to use"
  type        = string
  default     = "mysql"
}

variable "db_engine_version" {
  type        = string
  description = "the specific engine version to use"
}

variable "db_instance_identifier" {
  type        = string
  description = "unique identifier for this db instance"
}

variable "db_instance_class" {
  type        = string
  description = "the instance class where the mysql app will run"
}

variable "db_storage_specs" {
  type = object({
    storage_type          = string
    iops                  = optional(number)
    throughput            = optional(number)
    allocated_storage     = optional(number, 20)
    max_allocated_storage = optional(number)
  })
  description = "storage specifications"
  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.db_storage_specs.storage_type)
    error_message = "storage.type must be one of gp2, gp3, io1, io2."
  }
  validation {
    condition     = (var.db_storage_specs.storage_type == "gp3") && (var.db_storage_specs.allocated_storage < 400) && (var.db_storage_specs.iops != null || var.db_storage_specs.throughput != null) ? false : true
    error_message = "gp3 iops/throughput can only be set when allocated_storage is 400 GiB or more. Otherwise, you get a fixed baseline of 3000 IOPS and 125 MiB/s."
  }
  validation {
    condition     = var.db_storage_specs.storage_type == "gp2" ? (var.db_storage_specs.iops == null && var.db_storage_specs.throughput == null) : true
    error_message = "storage.type gp2 does not support iops and throughput."
  }
  validation {
    condition = contains(["io1", "io2"], var.db_storage_specs.storage_type) ? (
      var.db_storage_specs.throughput == null && var.db_storage_specs.iops != null && var.db_storage_specs.allocated_storage >= 100
    ) : true
    error_message = "io1/io2 require iops, at least 100 GiB, and no throughput."
  }
  validation {
    condition     = var.db_storage_specs.max_allocated_storage == null ? true : (var.db_storage_specs.max_allocated_storage > var.db_storage_specs.allocated_storage)
    error_message = "storage.max_allocated must be greater than storage.allocated."
  }
}


variable "db_encrypted" {
  type = object({
    encrypted  = optional(bool, true)
    kms_key_id = optional(string, null)
  })
  description = "whether to encrypt the db instance"
}

variable "db_primary_az" {
  type        = string
  description = "az where the primary instance will land"
}

variable "db_sg_name" {
  type        = string
  description = "the security group ids"
}

variable "db_port" {
  type        = number
  description = "the port on which the db will listen"
}

variable "multi_az" {
  type        = bool
  description = "whether to enable multi az"
}

variable "backup_retention_period" {
  type        = number
  description = "the number of days to retain the backup"
  default     = 0
}

variable "backup_window" {
  type        = string
  description = "the time of the day to create a snapshot of the db"
  default     = "07:00-09:00"
}

variable "db_maintenance_window" {
  type        = string
  description = "weekly 30 minute window when pending sys changes are applied"
  default     = "sun:05:00-sun:05:30"
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type = string
}