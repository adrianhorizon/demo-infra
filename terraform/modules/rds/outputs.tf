output "endpoint" {
  description = "Endpoint de la instancia RDS"
  value       = aws_db_instance.postgres.address
}

output "port" {
  description = "Puerto de PostgreSQL"
  value       = aws_db_instance.postgres.port
}

output "db_name" {
  description = "Nombre de la base de datos"
  value       = aws_db_instance.postgres.db_name
}

output "username" {
  description = "Usuario maestro"
  value       = aws_db_instance.postgres.username
  sensitive   = true
}
