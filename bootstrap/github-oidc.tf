# Roles that GitHub Actions assumes via OIDC to run `tofu plan` and `tofu apply`.
#
#   gha-ship-it-plan  - read-only; assumable from pull requests and main
#   gha-ship-it-apply - can write state and change app resources; assumable only from main
#
# Only workflows in the repository named by var.github_repository can assume them.
#
# These roles are applied by hand with admin credentials, never through CI, so a
# pipeline run cannot edit its own permissions. The apply role starts with access
# to state only; each app adds the permissions it needs to the apply policy below.

locals {
  state_bucket = "arn:aws:s3:::${var.tf_state_bucket}"
  app_state    = "${local.state_bucket}/apps/*"
  app_state_lk = "${local.state_bucket}/apps/*.tflock"
  github_owner = split("/", var.github_repository)[0]
  github_repo  = split("/", var.github_repository)[1]
  github_sub   = "repo:${local.github_owner}@${var.github_owner_id}/${local.github_repo}@${var.github_repository_id}"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "gha_plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "${local.github_sub}:pull_request",
        "${local.github_sub}:ref:refs/heads/main",
      ]
    }
  }
}

data "aws_iam_policy_document" "gha_apply_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.github_sub}:ref:refs/heads/main"]
    }
  }
}

# --- plan role ---

resource "aws_iam_role" "gha_plan" {
  name                 = "gha-ship-it-plan"
  assume_role_policy   = data.aws_iam_policy_document.gha_plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "gha_plan_readonly" {
  role       = aws_iam_role.gha_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "gha_plan_state" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket]
  }

  statement {
    actions   = ["s3:GetObject"]
    resources = [local.app_state]
  }

  statement {
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = [local.app_state_lk]
  }
}

resource "aws_iam_role_policy" "gha_plan_state" {
  name   = "opentofu-state"
  role   = aws_iam_role.gha_plan.id
  policy = data.aws_iam_policy_document.gha_plan_state.json
}

# --- apply role ---

resource "aws_iam_role" "gha_apply" {
  name                 = "gha-ship-it-apply"
  assume_role_policy   = data.aws_iam_policy_document.gha_apply_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "gha_apply_readonly" {
  role       = aws_iam_role.gha_apply.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "gha_apply" {
  statement {
    sid       = "OpenTofuStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket]
  }

  statement {
    sid       = "OpenTofuStateObjects"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [local.app_state]
  }

  # Reads come from the ReadOnlyAccess policy attached above.
  statement {
    sid = "GhaPrometheusDynamoDB"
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
    sid = "GhaPrometheusIamRoles"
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
    sid = "GhaPrometheusIamBounded"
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
    sid       = "GhaPrometheusIamAttach"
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
    sid = "GhaPrometheusLogs"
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
}

resource "aws_iam_role_policy" "gha_apply" {
  name   = "opentofu-apply"
  role   = aws_iam_role.gha_apply.id
  policy = data.aws_iam_policy_document.gha_apply.json
}
