# What CI may do for the gha-prometheus app (apps/gha-prometheus/).
#
# The apply role gets the app's write permissions as its own inline policy,
# scoped to the gha-prometheus prefix. Reads come from the ReadOnlyAccess
# policy attached in github-oidc.tf.
#
# The apply role can create app roles and write their policies, so it could
# grant one of them anything. Each app role must therefore carry the app's
# permissions boundary, which caps the role at what the boundary lists whatever
# its own policies say. The boundary lives outside the app prefix, and CI has
# no permission to change it.

# --- permissions boundary ---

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

# --- apply role permissions ---

data "aws_iam_policy_document" "gha_apply_gha_prometheus" {
  statement {
    sid = "DynamoDB"
    actions = [
      "dynamodb:CreateTable",
      "dynamodb:DeleteTable",
      "dynamodb:UpdateTable",
      "dynamodb:UpdateContinuousBackups",
      "dynamodb:UpdateTimeToLive",
      "dynamodb:TagResource",
      "dynamodb:UntagResource",
    ]
    resources = ["arn:aws:dynamodb:${var.aws_region}:${var.aws_account_id}:table/gha-prometheus*"]
  }

  # Actions that cannot widen what a role may do.
  statement {
    sid = "IamRoles"
    actions = [
      "iam:DeleteRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
    ]
    resources = ["arn:aws:iam::${var.aws_account_id}:role/gha-prometheus*"]
  }

  # Creating a role and changing its policies require the app's boundary: the
  # one being set, or the one the role already has. Setting that boundary on a
  # role is allowed; removing it (DeleteRolePermissionsBoundary) is not.
  statement {
    sid = "IamBounded"
    actions = [
      "iam:CreateRole",
      "iam:PutRolePermissionsBoundary",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
    ]
    resources = ["arn:aws:iam::${var.aws_account_id}:role/gha-prometheus*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [aws_iam_policy.gha_prometheus_boundary.arn]
    }
  }

  statement {
    sid       = "IamAttach"
    actions   = ["iam:AttachRolePolicy"]
    resources = ["arn:aws:iam::${var.aws_account_id}:role/gha-prometheus*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [aws_iam_policy.gha_prometheus_boundary.arn]
    }

    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"
      values   = ["arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"]
    }
  }

  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:TagResource",
      "logs:UntagResource",
      "logs:TagLogGroup",
      "logs:UntagLogGroup",
    ]
    resources = ["arn:aws:logs:${var.aws_region}:${var.aws_account_id}:log-group:/aws/lambda/gha-prometheus*"]
  }

  statement {
    sid = "EcrRepositories"
    actions = [
      "ecr:CreateRepository",
      "ecr:DeleteRepository",
      "ecr:PutImageTagMutability",
      "ecr:PutImageScanningConfiguration",
      "ecr:TagResource",
      "ecr:UntagResource",
    ]
    resources = ["arn:aws:ecr:${var.aws_region}:${var.aws_account_id}:repository/gha-prometheus*"]
  }

  statement {
    sid = "EcrPush"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
    ]
    resources = ["arn:aws:ecr:${var.aws_region}:${var.aws_account_id}:repository/gha-prometheus*"]
  }

  statement {
    sid = "EcrPullAndPolicy"
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:SetRepositoryPolicy",
      "ecr:DeleteRepositoryPolicy",
    ]
    resources = ["arn:aws:ecr:${var.aws_region}:${var.aws_account_id}:repository/gha-prometheus*"]
  }

  statement {
    sid = "LambdaFunction"
    actions = [
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:PutFunctionConcurrency",
      "lambda:DeleteFunctionConcurrency",
      "lambda:AddPermission",
      "lambda:RemovePermission",
      "lambda:CreateFunctionUrlConfig",
      "lambda:UpdateFunctionUrlConfig",
      "lambda:DeleteFunctionUrlConfig",
      "lambda:TagResource",
      "lambda:UntagResource",
    ]
    resources = ["arn:aws:lambda:${var.aws_region}:${var.aws_account_id}:function:gha-prometheus*"]
  }

  statement {
    sid       = "IamPassRole"
    actions   = ["iam:PassRole"]
    resources = ["arn:aws:iam::${var.aws_account_id}:role/gha-prometheus*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }

  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "gha_apply_gha_prometheus" {
  name   = "gha-prometheus"
  role   = aws_iam_role.gha_apply.id
  policy = data.aws_iam_policy_document.gha_apply_gha_prometheus.json
}
