locals {
  function_name = "gha-prometheus"
  # The tag of the upstream image, copied into ECR by the workflow.
  image_tag = trimspace(file("${path.module}/image-tag"))
}

resource "aws_lambda_function" "app" {
  function_name = local.function_name
  role          = aws_iam_role.function.arn
  package_type  = "Image"
  image_uri     = "${aws_ecr_repository.app.repository_url}:${local.image_tag}"
  architectures = ["arm64"]

  # GitHub waits 10 seconds for a webhook delivery.
  timeout     = 9
  memory_size = 512

  reserved_concurrent_executions = 10

  environment {
    variables = {
      GHA_PROMETHEUS_STORE          = "dynamodb"
      GHA_PROMETHEUS_DYNAMODB_TABLE = aws_dynamodb_table.metrics.name
      GHA_PROMETHEUS_WEBHOOK_SECRET = var.webhook_secret
      GHA_PROMETHEUS_METRICS_TOKEN  = var.metrics_token
      GITHUB_TOKEN                  = var.github_token
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.function,
    aws_iam_role_policy_attachment.function_logs,
    aws_iam_role_policy.function_dynamodb,
    aws_ecr_repository_policy.app,
  ]
}

# GitHub and the scraper cannot sign requests for AWS, so the URL has no auth
# and the app checks the webhook signature and metrics token itself.
resource "aws_lambda_function_url" "app" {
  function_name      = aws_lambda_function.app.function_name
  authorization_type = "NONE"
}

resource "aws_lambda_permission" "url" {
  statement_id           = "url"
  function_name          = aws_lambda_function.app.function_name
  action                 = "lambda:InvokeFunctionUrl"
  principal              = "*"
  function_url_auth_type = "NONE"
}

resource "aws_lambda_permission" "url_invoke" {
  statement_id             = "url-invoke"
  function_name            = aws_lambda_function.app.function_name
  action                   = "lambda:InvokeFunction"
  principal                = "*"
  invoked_via_function_url = true
}
