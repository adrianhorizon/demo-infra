variable "aws_region" {
  description = "Región AWS donde desplegar la infraestructura (Virginia = us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre del proyecto (prefijo para recursos)"
  type        = string
  default     = "users-microservice"
}

variable "db_username" {
  description = "Usuario de la base de datos PostgreSQL"
  type        = string
  default     = "postgres"
  sensitive   = true
}

variable "db_password" {
  description = "Contraseña de la base de datos PostgreSQL"
  type        = string
  sensitive   = true
}

variable "app_image_tag" {
  description = "Tag de la imagen Docker a desplegar en App Runner (ej: latest o versión)"
  type        = string
  default     = "latest"
}

variable "app_port" {
  description = "Puerto en el que escucha la aplicación (App Runner usa 8080)"
  type        = number
  default     = 8080
}

variable "environment" {
  description = "Entorno de despliegue: dev o prod"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "El entorno debe ser 'dev' o 'prod'."
  }
}

# Capacidad reservada y escalado App Runner
variable "apprunner_min_instances" {
  description = "Número mínimo de instancias (capacidad reservada)"
  type        = number
  default     = 1
}

variable "apprunner_max_instances" {
  description = "Número máximo de instancias"
  type        = number
  default     = 4
}

# Build y push de la imagen al ECR durante terraform apply (todo en uno)
variable "push_image_on_apply" {
  description = "Si es true, en 'terraform apply' se construye la imagen Docker y se sube al ECR antes de crear App Runner. Requiere Docker y AWS CLI. Pon false en CI o si prefieres subir la imagen aparte."
  type        = bool
  default     = true
}

