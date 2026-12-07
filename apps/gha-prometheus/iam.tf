data "aws_iam_policy_document" "function_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# Defined in bootstrap/. CI may create and change app roles only with it.
data "aws_iam_policy" "boundary" {
  name = "gha-ship-it-gha-prometheus-boundary"
}

resource "aws_iam_role" "function" {
  name                 = "gha-prometheus-lambda"
  assume_role_policy   = data.aws_iam_policy_document.function_trust.json
  permissions_boundary = data.aws_iam_policy.boundary.arn
}

resource "aws_iam_role_policy_attachment" "function_logs" {
  role       = aws_iam_role.function.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "aws_iam_policy_document" "function_dynamodb" {
  statement {
    actions   = ["dynamodb:UpdateItem", "dynamodb:Scan"]
    resources = [aws_dynamodb_table.metrics.arn]
  }
}

resource "aws_iam_role_policy" "function_dynamodb" {
  name   = "dynamodb"
  role   = aws_iam_role.function.id
  policy = data.aws_iam_policy_document.function_dynamodb.json
}
