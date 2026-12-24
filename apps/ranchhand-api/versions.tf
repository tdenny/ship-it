terraform {
  required_version = ">= 1.10"

  # hashicorp/* matches the existing state and the api module's requirements.
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}
