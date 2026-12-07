# Permissions boundaries for the IAM roles that apps create through CI.
#
# The apply role can create app roles and write their policies, so it could
# grant one of them anything. Each app role must carry its app's boundary (see
# the conditions in github-oidc.tf), which caps the role at what is listed here
# whatever its own policies say. The boundary lives outside the app prefix, and
# CI has no permission to change it.

data "aws_iam_policy_document" "gha_prometheus_boundary" {
  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:${var.aws_region}:${var.aws_account_id}:log-group:/aws/lambda/gha-prometheus*"]
  }

  statement {
    sid = "DynamoDBItems"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:Query",
      "dynamodb:Scan",
    ]
    resources = [
      "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/gha-prometheus*",
      "arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/gha-prometheus*/index/*",
    ]
  }
}

resource "aws_iam_policy" "gha_prometheus_boundary" {
  name        = "gha-ship-it-gha-prometheus-boundary"
  description = "Upper limit on the permissions of gha-prometheus roles created by CI."
  policy      = data.aws_iam_policy_document.gha_prometheus_boundary.json
}
