#!/usr/bin/env bash
# Prueba el API con Docker Compose levantado (health + CRUD de usuarios).
# Uso: ./scripts/test-docker-api.sh   o   bash scripts/test-docker-api.sh

set -e
BASE_URL="${BASE_URL:-http://localhost:3000}"
MAX_WAIT=60

echo "→ Esperando API en $BASE_URL (máx. ${MAX_WAIT}s)..."
for i in $(seq 1 "$MAX_WAIT"); do
  if curl -sf "$BASE_URL" > /dev/null 2>&1; then
    echo "  API lista."
    break
  fi
  if [ "$i" -eq "$MAX_WAIT" ]; then
    echo "  Timeout. ¿Está corriendo 'docker compose up'?"
    exit 1
  fi
  sleep 1
done

echo ""
echo "→ GET / (health)"
curl -sf "$BASE_URL" | head -c 200
echo -e "\n"

echo "→ POST /users (crear usuario 1 – Ana)"
CREATE1=$(curl -sf -X POST "$BASE_URL/users" \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana","email":"ana@test.com"}')
echo "$CREATE1" | head -c 300
echo ""

ID1=$(echo "$CREATE1" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
if [ -z "$ID1" ]; then
  echo "Error: no se obtuvo id del usuario 1."
  exit 1
fi
echo "  id: $ID1"
echo ""

echo "→ POST /users (crear usuario 2 – Bob)"
CREATE2=$(curl -sf -X POST "$BASE_URL/users" \
  -H "Content-Type: application/json" \
  -d '{"name":"Bob","email":"bob@test.com"}')
echo "$CREATE2" | head -c 300
echo ""

ID2=$(echo "$CREATE2" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
if [ -z "$ID2" ]; then
  echo "Error: no se obtuvo id del usuario 2."
  exit 1
fi
echo "  id: $ID2"
echo ""

echo "→ GET /users/$ID1 (obtener usuario 1)"
curl -sf "$BASE_URL/users/$ID1" | head -c 300
echo -e "\n"

echo "→ PATCH /users/$ID1 (actualizar usuario 1)"
curl -sf -X PATCH "$BASE_URL/users/$ID1" \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana García"}' | head -c 300
echo -e "\n"

echo "→ DELETE /users/$ID1 (eliminar solo usuario 1)"
curl -sf -X DELETE "$BASE_URL/users/$ID1" -w " HTTP %{http_code}\n" -o /dev/null

echo "→ GET /users/$ID1 (debe dar 404)"
CODE=$(curl -sf -w "%{http_code}" -o /dev/null "$BASE_URL/users/$ID1")
if [ "$CODE" = "404" ]; then
  echo "  OK: 404"
else
  echo "  Esperado 404, recibido: $CODE"
  exit 1
fi
echo ""

echo "→ GET /users/$ID2 (usuario 2 debe seguir existiendo)"
CODE2=$(curl -sf -w "%{http_code}" -o /tmp/user2.json "$BASE_URL/users/$ID2")
if [ "$CODE2" = "200" ]; then
  echo "  OK: 200"
  head -c 200 /tmp/user2.json
  echo ""
else
  echo "  Esperado 200, recibido: $CODE2"
  exit 1
fi

echo ""
echo "✓ Pruebas del API completadas."
