variable "repository_name" {
  description = "Nombre del repositorio ECR"
  type        = string
}

variable "keep_last_n_images" {
  description = "Número de imágenes a conservar (resto se elimina)"
  type        = number
  default     = 5
}

variable "scan_on_push" {
  description = "Escanear imagen al hacer push"
  type        = bool
  default     = true
}
