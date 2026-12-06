resource "aws_dynamodb_table" "metrics" {
  name         = "gha-prometheus"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "workflow_id"
  range_key    = "series"

  attribute {
    name = "workflow_id"
    type = "S"
  }

  attribute {
    name = "series"
    type = "S"
  }
}
