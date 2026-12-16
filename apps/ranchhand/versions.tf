terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "opentofu/aws"
      version = "~> 6.0"
    }
  }
}
