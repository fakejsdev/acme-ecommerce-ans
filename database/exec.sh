#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"
CONTAINER_NAME="app-mssql"
SQLCMD="/opt/mssql-tools18/bin/sqlcmd"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Brak pliku $ENV_FILE"
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

if [[ -z "${MSSQL_SA_PASSWORD:-}" ]]; then
  echo "Brak zmiennej MSSQL_SA_PASSWORD w $ENV_FILE"
  exit 1
fi

echo "Czekam na gotowość kontenera $CONTAINER_NAME..."
for i in {1..30}; do
  if docker exec "$CONTAINER_NAME" "$SQLCMD" -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -Q "SELECT 1" >/dev/null 2>&1; then
    break
  fi
  if [[ "$i" -eq 30 ]]; then
    echo "Timeout: SQL Server w kontenerze $CONTAINER_NAME nie odpowiada."
    exit 1
  fi
  sleep 1
done

SCRIPTS=(
  "01_schema.sql"
  "03_seed.sql"
  "02_programmability.sql"
  "11_outbox.sql"
  "10_schema_orchistrator.sql"
)

for file in "${SCRIPTS[@]}"; do
  echo "Uruchamiam $file..."
  docker exec -i "$CONTAINER_NAME" "$SQLCMD" -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b < "$SCRIPT_DIR/$file"
done

echo "Gotowe! Wszystkie skrypty SQL wykonane poprawnie."
