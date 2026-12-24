variable "aws_region" {
  description = "AWS region of the ranchhand account's resources."
  type        = string
  default     = "us-east-2"
}

variable "ranchhand_role_arn" {
  description = "Role in the ranchhand account to assume: the plan role for plans, the apply role for applies (RANCHHAND_API_PLAN_ROLE_ARN, RANCHHAND_API_APPLY_ROLE_ARN)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/gha-ship-it-ranchhand-api-(plan|apply)$", var.ranchhand_role_arn))
    error_message = "Must be the ARN of gha-ship-it-ranchhand-api-plan or gha-ship-it-ranchhand-api-apply."
  }
}

variable "frontend_origin" {
  description = "Origin of the frontend (scheme and host, no trailing slash), allowed to call the API from a browser."
  type        = string

  validation {
    condition     = can(regex("^https?://[^/]+$", var.frontend_origin))
    error_message = "frontend_origin must be a scheme and host with no path or trailing slash."
  }
}

variable "grafana_otlp_endpoint" {
  description = "Grafana Cloud OTLP gateway URL (e.g. https://otlp-gateway-prod-us-east-0.grafana.net/otlp). Leave empty to disable telemetry export."
  type        = string
  default     = ""
}

variable "grafana_instance_id" {
  description = "Grafana Cloud stack instance ID, used as the OTLP basic-auth username."
  type        = string
  default     = ""
}

variable "grafana_loki_endpoint" {
  description = "Grafana Cloud Loki push URL (e.g. https://logs-prod-012.grafana.net/loki/api/v1/push). Leave empty to disable log shipping."
  type        = string
  default     = ""
}

variable "grafana_loki_user" {
  description = "Grafana Cloud Loki user ID (the numeric Logs username, not the stack instance ID), used as the basic-auth username."
  type        = string
  default     = ""
}
