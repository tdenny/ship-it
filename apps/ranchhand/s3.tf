locals {
  account_id      = split(":", var.ranchhand_role_arn)[4]
  frontend_bucket = "ranchhand-frontend-${local.account_id}"
}

import {
  to = aws_s3_bucket.frontend
  id = local.frontend_bucket
}

import {
  to = aws_s3_bucket_public_access_block.frontend
  id = local.frontend_bucket
}

import {
  to = aws_s3_bucket_website_configuration.frontend
  id = local.frontend_bucket
}

resource "aws_s3_bucket" "frontend" {
  bucket = local.frontend_bucket
}

# Private by default: every apply re-blocks public access. To test, turn off
# "Block all public access" in the console
resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_website_configuration" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  index_document {
    suffix = "index.html"
  }
}
