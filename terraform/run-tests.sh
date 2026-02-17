#!/usr/bin/env bash
# Pruebas de Terraform: validación (siempre) y plan opcional (con AWS y db_password).
# Uso:
#   ./run-tests.sh              → solo fmt + init + validate (no requiere AWS)
#   TF_VAR_db_password=xxx ./run-tests.sh   → además ejecuta plan para dev (requiere AWS)
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Fase 1: Formato y validación (sin AWS) ==="
./validate.sh

echo ""
echo "=== Fase 2: Plan (opcional) ==="
if [ -z "${TF_VAR_db_password}" ]; then
  echo "  Omitido: define TF_VAR_db_password para ejecutar 'terraform plan' con envs/dev.tfvars"
  echo "  Ejemplo: TF_VAR_db_password=secret ./run-tests.sh"
  exit 0
fi

echo "  Ejecutando terraform plan -var-file=envs/dev.tfvars ..."
terraform init -input=false
terraform plan -var-file=envs/dev.tfvars -input=false -detailed-exitcode -out=/dev/null
EXIT=$?
if [ "$EXIT" -eq 0 ]; then
  echo "  Plan OK (sin cambios)"
  exit 0
fi
if [ "$EXIT" -eq 2 ]; then
  echo "  Plan OK (hay cambios pendientes; código 2 es esperado)"
  exit 0
fi
exit "$EXIT"
