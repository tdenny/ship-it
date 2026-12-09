variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-2"
}

variable "webhook_secret" {
  description = "Secret that GitHub signs webhook deliveries with (GHA_PROMETHEUS_WEBHOOK_SECRET)."
  type        = string
  sensitive   = true
}

variable "metrics_token" {
  description = "Bearer token required to read /metrics (GHA_PROMETHEUS_METRICS_TOKEN)."
  type        = string
  sensitive   = true
}

variable "github_token" {
  description = "Token the app uses to call the GitHub API (GITHUB_TOKEN)."
  type        = string
  sensitive   = true
}
