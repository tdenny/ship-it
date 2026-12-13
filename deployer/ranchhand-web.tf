# The role that deploys the ranchhand frontend, in the ranchhand AWS account.
#
# It was created by ranchhand's own OpenTofu and is imported here. It can only
# write files into the frontend bucket; it cannot change infrastructure.
#
# Its trust policy still names ranchhand's repository, as it was imported.

locals {
  ranchhand_account_id    = split(":", var.ranchhand_admin_role_arn)[4]
  ranchhand_bucket        = "ranchhand-frontend-${local.ranchhand_account_id}"
  ranchhand_oidc_provider = "arn:aws:iam::${local.ranchhand_account_id}:oidc-provider/token.actions.githubusercontent.com"
}

resource "aws_iam_openid_connect_provider" "ranchhand_github" {
  provider = aws.ranchhand

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "ranchhand_web_deploy_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.ranchhand_github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.ranchhand_github_sub}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "ranchhand_web_deploy" {
  provider = aws.ranchhand

  name                 = "gha-ranchhand-frontend-deploy"
  assume_role_policy   = data.aws_iam_policy_document.ranchhand_web_deploy_trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "ranchhand_web_deploy" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::${local.ranchhand_bucket}"]
  }

  statement {
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::${local.ranchhand_bucket}/*"]
  }
}

resource "aws_iam_role_policy" "ranchhand_web_deploy" {
  provider = aws.ranchhand

  name   = "frontend-deploy"
  role   = aws_iam_role.ranchhand_web_deploy.id
  policy = data.aws_iam_policy_document.ranchhand_web_deploy.json
}

import {
  provider = aws.ranchhand
  to       = aws_iam_openid_connect_provider.ranchhand_github
  id       = local.ranchhand_oidc_provider
}

import {
  provider = aws.ranchhand
  to       = aws_iam_role.ranchhand_web_deploy
  id       = "gha-ranchhand-frontend-deploy"
}

import {
  provider = aws.ranchhand
  to       = aws_iam_role_policy.ranchhand_web_deploy
  id       = "gha-ranchhand-frontend-deploy:frontend-deploy"
}
