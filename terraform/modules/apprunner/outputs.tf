output "access_role_arn" {
  description = "ARN del rol IAM para acceso a ECR (GitHub Actions secret ROLE_ARN_APP_RUNNER)"
  value       = aws_iam_role.apprunner_access.arn
}

output "service_id" {
  description = "ID del servicio App Runner"
  value       = aws_apprunner_service.app.service_id
}

output "service_arn" {
  description = "ARN del servicio App Runner"
  value       = aws_apprunner_service.app.arn
}

output "service_url" {
  description = "URL base del servicio (hostname)"
  value       = aws_apprunner_service.app.service_url
}

output "service_url_https" {
  description = "URL completa HTTPS del servicio"
  value       = "https://${aws_apprunner_service.app.service_url}"
}
