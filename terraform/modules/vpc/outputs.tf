output "vpc_id" {
  description = "ID de la VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs de subredes públicas"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs de subredes privadas"
  value       = aws_subnet.private[*].id
}

output "cidr_block" {
  description = "CIDR de la VPC"
  value       = aws_vpc.main.cidr_block
}
