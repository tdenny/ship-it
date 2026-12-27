output "api_endpoint" {
  description = "Base URL of the API."
  value       = module.api.api_endpoint
}

output "cognito_user_pool_id" {
  description = "ID of the Cognito user pool, or null when Cognito is disabled."
  value       = module.api.cognito_user_pool_id
}

output "cognito_issuer" {
  description = "OIDC issuer URL of the user pool, or null when Cognito is disabled."
  value       = module.api.cognito_issuer
}

output "cognito_app_client_id" {
  description = "ID of the public PKCE app client, or null when Cognito is disabled."
  value       = module.api.cognito_app_client_id
}

output "cognito_domain" {
  description = "Hosted UI domain, or null when no domain prefix is set."
  value       = module.api.cognito_domain
}
