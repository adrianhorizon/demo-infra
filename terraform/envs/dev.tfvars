# Variables para entorno de desarrollo
# Uso: terraform apply -var-file=envs/dev.tfvars

environment   = "dev"
aws_region    = "us-east-1"
project_name  = "users-microservice"
app_port      = 8080
app_image_tag = "latest"

# Capacidad App Runner
apprunner_min_instances = 1
apprunner_max_instances = 3

# true = terraform apply hace build + push al ECR (requiere Docker). false = solo infra, subes imagen aparte.
push_image_on_apply = true

db_username = "postgres"
# db_password: definir en terraform.tfvars o -var="db_password=..."
