resource "aws_cloudwatch_log_group" "function" {
  name              = "/aws/lambda/gha-prometheus"
  retention_in_days = 30
}
