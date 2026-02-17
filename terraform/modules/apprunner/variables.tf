variable "name_prefix" {
  description = "Prefijo para nombres de recursos"
  type        = string
}

variable "service_name" {
  description = "Nombre del servicio App Runner (ej. repo-name-env para GitHub Actions)"
  type        = string
}

variable "ecr_repository_url" {
  description = "URL del repositorio ECR (imagen)"
  type        = string
}

variable "image_tag" {
  description = "Tag de la imagen a desplegar"
  type        = string
  default     = "latest"
}

variable "app_port" {
  description = "Puerto de la aplicación (App Runner usa 8080)"
  type        = number
  default     = 8080
}

variable "cpu" {
  description = "CPU asignada (256, 512, 1024, 2048, 4096)"
  type        = string
  default     = "1024"
}

variable "memory" {
  description = "Memoria en MB (512, 1024, 2048, 3072, 4096)"
  type        = string
  default     = "2048"
}

variable "private_subnet_ids" {
  description = "IDs de subredes privadas para el VPC connector"
  type        = list(string)
}

variable "vpc_connector_sg_id" {
  description = "ID del security group del VPC connector"
  type        = string
}

variable "db_host" {
  description = "Host de la base de datos"
  type        = string
}

variable "db_port" {
  description = "Puerto de la base de datos"
  type        = number
}

variable "db_username" {
  description = "Usuario de la base de datos"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Contraseña de la base de datos"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Nombre de la base de datos"
  type        = string
}

variable "min_instances" {
  description = "Número mínimo de instancias (capacidad reservada)"
  type        = number
  default     = 1
}

variable "max_instances" {
  description = "Número máximo de instancias"
  type        = number
  default     = 4
}

variable "auto_deployments_enabled" {
  description = "Despliegue automático al detectar nueva imagen"
  type        = bool
  default     = false
}

variable "health_check_path" {
  description = "Ruta para el health check"
  type        = string
  default     = "/"
}
