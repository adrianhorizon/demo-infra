variable "name_prefix" {
  description = "Prefijo para nombres de recursos"
  type        = string
}

variable "subnet_ids" {
  description = "IDs de subredes privadas para RDS"
  type        = list(string)
}

variable "security_group_ids" {
  description = "IDs de security groups para RDS"
  type        = list(string)
}

variable "db_name" {
  description = "Nombre de la base de datos"
  type        = string
  default     = "users_db"
}

variable "username" {
  description = "Usuario maestro de la BD"
  type        = string
  sensitive   = true
}

variable "password" {
  description = "Contraseña del usuario maestro"
  type        = string
  sensitive   = true
}

variable "engine_version" {
  description = "Versión del motor PostgreSQL (ej. 16)"
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "Clase de instancia RDS"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Almacenamiento asignado (GB)"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Almacenamiento máximo para autoscaling (GB)"
  type        = number
  default     = 100
}

variable "multi_az" {
  description = "Habilitar Multi-AZ"
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "No crear snapshot final al destruir"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Proteger de borrado accidental"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Días de retención de backups"
  type        = number
  default     = 7
}
