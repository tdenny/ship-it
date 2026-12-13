provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "ship-it"
      ManagedBy = "opentofu"
    }
  }
}

provider "aws" {
  alias  = "ranchhand"
  region = var.aws_region

  default_tags {
    tags = {
      Project = "ranchhand"
      source  = "terraform"
    }
  }

  assume_role {
    role_arn = var.ranchhand_admin_role_arn
  }
}
