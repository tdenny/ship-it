output "dynamodb_table_name" {
  description = "Value for GHA_PROMETHEUS_DYNAMODB_TABLE."
  value       = aws_dynamodb_table.metrics.name
}

output "dynamodb_table_arn" {
  description = "ARN of the metrics table."
  value       = aws_dynamodb_table.metrics.arn
}

output "ecr_repository_url" {
  description = "Repository the workflow copies the image into."
  value       = aws_ecr_repository.app.repository_url
}

output "function_url" {
  description = "Base URL for the GitHub webhook (/webhook) and the scraper (/metrics)."
  value       = aws_lambda_function_url.app.function_url
}
