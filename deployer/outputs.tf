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

output "ranchhand_plan_role_arn" {
  description = "Role in the ranchhand account for the apps/ranchhand-web plan."
  value       = aws_iam_role.ranchhand_plan.arn
}

output "ranchhand_apply_role_arn" {
  description = "Role in the ranchhand account for the apps/ranchhand-web apply."
  value       = aws_iam_role.ranchhand_apply.arn
}

output "ranchhand_api_plan_role_arn" {
  description = "Role in the ranchhand account for the apps/ranchhand-api plan."
  value       = aws_iam_role.ranchhand_api_plan.arn
}

output "ranchhand_api_apply_role_arn" {
  description = "Role in the ranchhand account for the apps/ranchhand-api apply."
  value       = aws_iam_role.ranchhand_api_apply.arn
}

output "ranchhand_api_boundary_arn" {
  description = "Permissions boundary the ranchhand API's service roles must carry."
  value       = aws_iam_policy.ranchhand_api_boundary.arn
}
