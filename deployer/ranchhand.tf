# What ship-it manages in the ranchhand AWS account, reached through the
# aws.ranchhand provider alias (providers.tf).
#
# Three roles, with different trust and permissions:
#
#   gha-ranchhand-frontend-deploy - writes the frontend's files into its bucket;
#                                   assumable by this repository's main branch
#                                   through GitHub OIDC. It was created by
#                                   ranchhand's own OpenTofu and is imported.
#   gha-ship-it-ranchhand-plan    - read-only, for apps/ranchhand/ plans;
#                                   assumable only by gha-ship-it-plan
#   gha-ship-it-ranchhand-apply   - changes the frontend bucket's configuration;
#                                   assumable only by gha-ship-it-apply
#
# For the last two, CI first assumes its own role in the ship-it account, which
# holds the state, then the matching role here. Only those two roles are
# trusted, so the GitHub OIDC rules (plan from pull requests, apply from main
# only) carry over.
#
# The apply role has no IAM permissions and no bucket policy permission, so a
# pipeline run cannot widen its own access or make the bucket public. A bucket
# policy for public reads is added by hand.

locals {
  ranchhand_account_id    = split(":", var.ranchhand_admin_role_arn)[4]
  ranchhand_bucket        = "ranchhand-frontend-${local.ranchhand_account_id}"
  ranchhand_oidc_provider = "arn:aws:iam::${local.ranchhand_account_id}:oidc-provider/token.actions.githubusercontent.com"
}

# --- web deploy role ---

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
      values   = ["${local.github_sub}:ref:refs/heads/main"]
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

# --- CI roles ---

data "aws_iam_policy_document" "ranchhand_plan_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [aws_iam_role.gha_plan.arn]
    }
  }
}

data "aws_iam_policy_document" "ranchhand_apply_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [aws_iam_role.gha_apply.arn]
    }
  }
}

# --- plan role ---

resource "aws_iam_role" "ranchhand_plan" {
  provider = aws.ranchhand

  name                 = "gha-ship-it-ranchhand-plan"
  assume_role_policy   = data.aws_iam_policy_document.ranchhand_plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "ranchhand_plan_readonly" {
  provider = aws.ranchhand

  role       = aws_iam_role.ranchhand_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# --- apply role ---

resource "aws_iam_role" "ranchhand_apply" {
  provider = aws.ranchhand

  name                 = "gha-ship-it-ranchhand-apply"
  assume_role_policy   = data.aws_iam_policy_document.ranchhand_apply_trust.json
  max_session_duration = 3600
}

# Read access for refresh and plan; the policy below adds the writes.
resource "aws_iam_role_policy_attachment" "ranchhand_apply_readonly" {
  provider = aws.ranchhand

  role       = aws_iam_role.ranchhand_apply.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "ranchhand_apply" {
  statement {
    sid = "FrontendBucket"
    actions = [
      "s3:CreateBucket",
      "s3:DeleteBucket",
      "s3:PutBucketPublicAccessBlock",
      "s3:PutBucketWebsite",
      "s3:DeleteBucketWebsite",
      "s3:PutBucketTagging",
    ]
    resources = ["arn:aws:s3:::${local.ranchhand_bucket}"]
  }
}

resource "aws_iam_role_policy" "ranchhand_apply" {
  provider = aws.ranchhand

  name   = "frontend-bucket"
  role   = aws_iam_role.ranchhand_apply.id
  policy = data.aws_iam_policy_document.ranchhand_apply.json
}

# --- letting the ship-it CI roles assume them ---

data "aws_iam_policy_document" "ship_it_assume_ranchhand_plan" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.ranchhand_plan.arn]
  }
}

resource "aws_iam_role_policy" "ship_it_assume_ranchhand_plan" {
  name   = "assume-ranchhand-plan"
  role   = aws_iam_role.gha_plan.id
  policy = data.aws_iam_policy_document.ship_it_assume_ranchhand_plan.json
}

data "aws_iam_policy_document" "ship_it_assume_ranchhand_apply" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.ranchhand_apply.arn]
  }
}

resource "aws_iam_role_policy" "ship_it_assume_ranchhand_apply" {
  name   = "assume-ranchhand-apply"
  role   = aws_iam_role.gha_apply.id
  policy = data.aws_iam_policy_document.ship_it_assume_ranchhand_apply.json
}
