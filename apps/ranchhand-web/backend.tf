terraform {
  backend "s3" {
    key          = "apps/ranchhand-web/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
