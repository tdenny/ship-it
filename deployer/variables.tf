variable "aws_region" {
  description = "AWS region to deploy into. Must match the region of the state bucket in backend.tf."
  type        = string
  default     = "us-east-2"
}

variable "aws_account_id" {
  description = "ID of the AWS account the app resources live in, used to scope the apply role's permissions."
  type        = string
  default     = "767397843367"
}

variable "github_repository" {
  description = "GitHub repository (owner/name) whose workflows may assume the CI roles."
  type        = string
  default     = "tdenny/ship-it"
}

variable "github_owner_id" {
  description = "Numeric ID of the GitHub user or organization that owns the repository."
  type        = string
  default     = "3370329"
}

variable "github_repository_id" {
  description = "Numeric ID of the GitHub repository."
  type        = string
  default     = "1485955872"
}

variable "tf_state_bucket" {
  description = "Name of the S3 bucket holding OpenTofu state. Kept secret, so it has no default."
  type        = string
}

variable "ranchhand_admin_role_arn" {
  description = "ARN of the role in the ranchhand AWS account that this directory assumes to manage the ranchhand deploy role."
  type        = string
}

variable "ranchhand_github_sub" {
  description = "OIDC subject prefix (repo:owner@id/repo@id) that the ranchhand deploy role currently trusts."
  type        = string
}
