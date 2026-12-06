output "dynamodb_table_name" {
  description = "Value for GHA_PROMETHEUS_DYNAMODB_TABLE."
  value       = aws_dynamodb_table.metrics.name
}

output "dynamodb_table_arn" {
  description = "ARN of the metrics table."
  value       = aws_dynamodb_table.metrics.arn
}
