resource "aws_ecr_repository" "app" {
  name                 = "gha-prometheus"
  image_tag_mutability = "IMMUTABLE"
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "ecr_pull" {
  statement {
    sid = "LambdaPull"
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:sourceArn"
      values   = ["arn:aws:lambda:${var.aws_region}:${data.aws_caller_identity.current.account_id}:function:${local.function_name}"]
    }
  }
}

resource "aws_ecr_repository_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy     = data.aws_iam_policy_document.ecr_pull.json
}
