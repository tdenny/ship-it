variable "aws_region" {
  description = "AWS region of the ranchhand account's resources."
  type        = string
  default     = "us-east-2"
}

variable "ranchhand_role_arn" {
  description = "Role in the ranchhand account to assume: the plan role for plans, the apply role for applies (RANCHHAND_PLAN_ROLE_ARN, RANCHHAND_APPLY_ROLE_ARN)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/gha-ship-it-ranchhand-(plan|apply)$", var.ranchhand_role_arn))
    error_message = "Must be the ARN of gha-ship-it-ranchhand-plan or gha-ship-it-ranchhand-apply."
  }
}
