terraform {
  backend "s3" {
    key          = "apps/ranchhand-api/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
