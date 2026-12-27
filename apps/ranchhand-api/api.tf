locals {
  account_id = split(":", var.ranchhand_role_arn)[4]

  # Defined in deployer/ranchhand-api.tf. The apply role may create and change
  # the API's IAM roles only when they carry it.
  permissions_boundary = "arn:aws:iam::${local.account_id}:policy/gha-ship-it-ranchhand-api-boundary"
}

module "api" {
  source = "git::https://github.com/ranchhand-dev/terraform-aws-ranchhand-api.git?ref=v0.3.0"

  permissions_boundary  = local.permissions_boundary
  lambda_zip_path       = "${path.module}/.build/api.zip"
  cors_allow_origin     = var.frontend_origin
  grafana_otlp_endpoint = var.grafana_otlp_endpoint
  grafana_instance_id   = var.grafana_instance_id

  enable_cognito        = false
  cognito_callback_urls = [var.frontend_origin]
  cognito_logout_urls   = [var.frontend_origin]
  cognito_domain_prefix = ""
}
