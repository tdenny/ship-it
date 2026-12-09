resource "aws_ecr_repository" "app" {
  name                 = "gha-prometheus"
  image_tag_mutability = "IMMUTABLE"
}
