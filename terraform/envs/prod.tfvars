# Variables para entorno de producción
# Uso: terraform apply -var-file=envs/prod.tfvars

environment   = "prod"
aws_region    = "us-east-1"
project_name  = "users-microservice"
app_port      = 8080
app_image_tag = "latest"

# Capacidad App Runner (más instancias reservadas en prod)
apprunner_min_instances = 2
apprunner_max_instances = 10

push_image_on_apply = true

db_username = "postgres"
# db_password: usar contraseña fuerte y/o AWS Secrets Manager