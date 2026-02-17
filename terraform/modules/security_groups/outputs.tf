output "apprunner_sg_id" {
  description = "ID del security group del conector App Runner"
  value       = aws_security_group.apprunner.id
}

output "rds_sg_id" {
  description = "ID del security group de RDS"
  value       = aws_security_group.rds.id
}
