#!/usr/bin/env sh
# Valida configuración Terraform (formato y sintaxis).
set -e
cd "$(dirname "$0")"
terraform fmt -check -recursive -diff
terraform init -backend=false -input=false
terraform validate
