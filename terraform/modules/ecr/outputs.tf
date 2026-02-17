output "repository_url" {
  description = "URL del repositorio ECR"
  value       = aws_ecr_repository.app.repository_url
}

output "repository_name" {
  description = "Nombre del repositorio"
  value       = aws_ecr_repository.app.name
}

output "repository_arn" {
  description = "ARN del repositorio"
  value       = aws_ecr_repository.app.arn
}
