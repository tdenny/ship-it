# The credentials in the environment are for the ship-it account, which holds the
# state. The provider then assumes a role in the ranchhand account.
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = "ranchhand"
      source  = "terraform"
    }
  }

  assume_role {
    role_arn = var.ranchhand_role_arn
  }
}
