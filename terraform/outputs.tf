output "apprunner_access_role_arn" {
  description = "ARN del rol IAM para que App Runner acceda a ECR (secret ROLE_ARN_APP_RUNNER)"
  value       = module.apprunner.access_role_arn
}

output "apprunner_service_id" {
  description = "ID del servicio App Runner (para GitHub Actions)"
  value       = module.apprunner.service_id
}

output "apprunner_service_arn" {
  description = "ARN del servicio App Runner (para start-deployment)"
  value       = module.apprunner.service_arn
}

output "apprunner_service_url" {
  description = "URL directa del microservicio en App Runner"
  value       = module.apprunner.service_url_https
}

output "ecr_repository_url" {
  description = "URL del repositorio ECR donde subir la imagen Docker"
  value       = module.ecr.repository_url
}

output "ecr_repository_name" {
  description = "Nombre del repositorio ECR"
  value       = module.ecr.repository_name
}

output "rds_endpoint" {
  description = "Endpoint de la base de datos PostgreSQL (solo referencia)"
  value       = module.rds.endpoint
  sensitive   = true
}

output "public_url" {
  description = "URL pública del microservicio en App Runner"
  value       = module.apprunner.service_url_https
}
