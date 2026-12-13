output "gha_plan_role_arn" {
  description = "Role for the workflow's tofu plan job."
  value       = aws_iam_role.gha_plan.arn
}

output "gha_apply_role_arn" {
  description = "Role for the workflow's tofu apply job."
  value       = aws_iam_role.gha_apply.arn
}

output "ranchhand_web_deploy_role_arn" {
  description = "Role for the ranchhand web deploy job."
  value       = aws_iam_role.ranchhand_web_deploy.arn
}
