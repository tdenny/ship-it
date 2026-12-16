output "frontend_bucket" {
  description = "Bucket the web deploy writes to (RANCHHAND_WEB_BUCKET)."
  value       = aws_s3_bucket.frontend.id
}

output "frontend_url" {
  description = "Public URL of the frontend."
  value       = "http://${aws_s3_bucket_website_configuration.frontend.website_endpoint}"
}
