# What CI may do for the ranchhand-api app (apps/ranchhand-api/), in the
# ranchhand AWS account, reached through the aws.ranchhand provider alias.
#
# Two roles, one for each ship-it CI role. CI first assumes its own role in the
# ship-it account, which holds the state, then the matching role here, so the
# GitHub OIDC rules (plan from pull requests, apply from main only) carry over:
#
#   gha-ship-it-ranchhand-api-plan  - read-only; assumable only by gha-ship-it-plan
#   gha-ship-it-ranchhand-api-apply - changes the API's resources; assumable
#                                     only by gha-ship-it-apply
#
# The apply role can create the API's service roles and write their policies, so
# it could grant one of them anything. Each service role must therefore carry
# the permissions boundary below, which caps it at what the boundary lists
# whatever its own policies say. The boundary lives outside the ranchhand-*
# prefix, and CI has no permission to change it. The module must set it as
# permissions_boundary on the roles it creates.
#
# The apply role cannot create or edit users, remove a boundary, or attach
# managed policies.

# --- permissions boundary ---

data "aws_iam_policy_document" "ranchhand_api_boundary" {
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
      "arn:aws:dynamodb:${var.aws_region}:${local.ranchhand_account_id}:table/ranchhand-*",
      "arn:aws:dynamodb:${var.aws_region}:${local.ranchhand_account_id}:table/ranchhand-*/index/*",
    ]
  }

  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = [
      "arn:aws:logs:${var.aws_region}:${local.ranchhand_account_id}:log-group:/aws/lambda/ranchhand-*:*",
    ]
  }

  statement {
    sid       = "SsmParameters"
    actions   = ["ssm:GetParameter"]
    resources = ["arn:aws:ssm:${var.aws_region}:${local.ranchhand_account_id}:parameter/ranchhand/*"]
  }
}

resource "aws_iam_policy" "ranchhand_api_boundary" {
  provider = aws.ranchhand

  name        = "gha-ship-it-ranchhand-api-boundary"
  description = "Upper limit on the permissions of ranchhand API roles created by CI."
  policy      = data.aws_iam_policy_document.ranchhand_api_boundary.json
}

# --- plan role ---

resource "aws_iam_role" "ranchhand_api_plan" {
  provider = aws.ranchhand

  name                 = "gha-ship-it-ranchhand-api-plan"
  assume_role_policy   = data.aws_iam_policy_document.ranchhand_plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "ranchhand_api_plan_readonly" {
  provider = aws.ranchhand

  role       = aws_iam_role.ranchhand_api_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# --- apply role ---

resource "aws_iam_role" "ranchhand_api_apply" {
  provider = aws.ranchhand

  name                 = "gha-ship-it-ranchhand-api-apply"
  assume_role_policy   = data.aws_iam_policy_document.ranchhand_apply_trust.json
  max_session_duration = 3600
}

# Read access for refresh and plan; the policy below adds the writes.
resource "aws_iam_role_policy_attachment" "ranchhand_api_apply_readonly" {
  provider = aws.ranchhand

  role       = aws_iam_role.ranchhand_api_apply.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "ranchhand_api_apply" {
  statement {
    sid       = "Lambda"
    actions   = ["lambda:*"]
    resources = ["arn:aws:lambda:${var.aws_region}:${local.ranchhand_account_id}:function:ranchhand-*"]
  }

  statement {
    sid     = "DynamoDB"
    actions = ["dynamodb:*"]
    resources = [
      "arn:aws:dynamodb:${var.aws_region}:${local.ranchhand_account_id}:table/ranchhand-*",
      "arn:aws:dynamodb:${var.aws_region}:${local.ranchhand_account_id}:table/ranchhand-*/index/*",
    ]
  }

  statement {
    sid     = "LogGroups"
    actions = ["logs:*"]
    resources = [
      "arn:aws:logs:${var.aws_region}:${local.ranchhand_account_id}:log-group:/aws/lambda/ranchhand-*",
      "arn:aws:logs:${var.aws_region}:${local.ranchhand_account_id}:log-group:/aws/lambda/ranchhand-*:*",
      "arn:aws:logs:${var.aws_region}:${local.ranchhand_account_id}:log-group:/aws/apigateway/ranchhand-*",
      "arn:aws:logs:${var.aws_region}:${local.ranchhand_account_id}:log-group:/aws/apigateway/ranchhand-*:*",
    ]
  }

  # API Gateway needs these to set up access logging; they take no resource.
  statement {
    sid = "LogDelivery"
    actions = [
      "logs:CreateLogDelivery",
      "logs:UpdateLogDelivery",
      "logs:DeleteLogDelivery",
    ]
    resources = ["*"]
  }

  statement {
    sid = "SsmParameters"
    actions = [
      "ssm:PutParameter",
      "ssm:DeleteParameter",
      "ssm:AddTagsToResource",
      "ssm:RemoveTagsFromResource",
    ]
    resources = ["arn:aws:ssm:${var.aws_region}:${local.ranchhand_account_id}:parameter/ranchhand/*"]
  }

  # API Gateway v2 IAM resources are path-based, so they cannot be scoped by API name.
  statement {
    sid       = "ApiGateway"
    actions   = ["apigateway:*"]
    resources = ["arn:aws:apigateway:${var.aws_region}::/*"]
  }

  statement {
    sid       = "CognitoUserPools"
    actions   = ["cognito-idp:*"]
    resources = ["arn:aws:cognito-idp:${var.aws_region}:${local.ranchhand_account_id}:userpool/*"]
  }

  statement {
    sid       = "CognitoCreateUserPool"
    actions   = ["cognito-idp:CreateUserPool"]
    resources = ["*"]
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
    resources = ["arn:aws:iam::${local.ranchhand_account_id}:role/ranchhand-*"]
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
    ]
    resources = ["arn:aws:iam::${local.ranchhand_account_id}:role/ranchhand-*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [aws_iam_policy.ranchhand_api_boundary.arn]
    }
  }

  statement {
    sid       = "IamPassRole"
    actions   = ["iam:PassRole"]
    resources = ["arn:aws:iam::${local.ranchhand_account_id}:role/ranchhand-*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "ranchhand_api_apply" {
  provider = aws.ranchhand

  name   = "api"
  role   = aws_iam_role.ranchhand_api_apply.id
  policy = data.aws_iam_policy_document.ranchhand_api_apply.json
}

# --- letting the ship-it CI roles assume them ---

data "aws_iam_policy_document" "ship_it_assume_ranchhand_api_plan" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.ranchhand_api_plan.arn]
  }
}

resource "aws_iam_role_policy" "ship_it_assume_ranchhand_api_plan" {
  name   = "assume-ranchhand-api-plan"
  role   = aws_iam_role.gha_plan.id
  policy = data.aws_iam_policy_document.ship_it_assume_ranchhand_api_plan.json
}

data "aws_iam_policy_document" "ship_it_assume_ranchhand_api_apply" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.ranchhand_api_apply.arn]
  }
}

resource "aws_iam_role_policy" "ship_it_assume_ranchhand_api_apply" {
  name   = "assume-ranchhand-api-apply"
  role   = aws_iam_role.gha_apply.id
  policy = data.aws_iam_policy_document.ship_it_assume_ranchhand_api_apply.json
}
