resource "aws_db_subnet_group" "this" {
  name        = var.subnet_group.name
  subnet_ids  = var.subnet_group.subnet_ids
  description = "Private subnets for the app database"
}

resource "aws_security_group" "this" {
  name        = var.db_sg_name
  description = "Security group for the app database"
}

resource "aws_db_instance" "this" {
  identifier     = var.db_instance_identifier
  engine         = var.db_engine
  engine_version = var.db_engine_version
  db_name        = var.db_name
  instance_class = var.db_instance_class

  username = var.db_username
  password = var.db_password

  storage_type          = var.db_storage_specs.storage_type
  storage_throughput    = var.db_storage_specs.throughput
  iops                  = var.db_storage_specs.iops
  allocated_storage     = var.db_storage_specs.allocated_storage
  max_allocated_storage = var.db_storage_specs.max_allocated_storage
  storage_encrypted     = var.db_encrypted.encrypted
  kms_key_id            = var.db_encrypted.kms_key_id

  availability_zone      = var.db_primary_az
  vpc_security_group_ids = aws_db_subnet_group.this.id
  db_subnet_group_name   = aws_db_subnet_group.this.name
  publicly_accessible    = false
  port                   = var.db_port
  multi_az               = var.multi_az

  backup_retention_period = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.db_maintenance_window
}