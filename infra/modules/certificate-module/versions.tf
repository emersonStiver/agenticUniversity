terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "registry.terraform.io/hashicorp/aws"
      version = "6.70.0"
    }
  }
}