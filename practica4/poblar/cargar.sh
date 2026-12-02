#!/usr/bin/env bash
# Uso:  ./poblar/cargar.sh            (una sola orden; se puede repetir)
# Variables de entorno obligatorias (no hay credenciales en el repositorio):
#   PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE          conexion del usuario que crea el esquema
#   FARMACIA_ADMIN_PASSWORD FARMACIA_APP_PASSWORD FARMACIA_CONSULTA_PASSWORD   contrasenas de los 3 roles
# Opcionales: PERMITIR_RECHAZOS=1 (carga las filas validas y reporta las rechazadas), HASTA_MIGRACION=0|1|2
set -euo pipefail
cd "$(dirname "$0")/.."
faltan=()
for v in PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE FARMACIA_ADMIN_PASSWORD FARMACIA_APP_PASSWORD FARMACIA_CONSULTA_PASSWORD; do
  [ -n "${!v:-}" ] || faltan+=("$v")
done
if [ ${#faltan[@]} -gt 0 ]; then echo "Faltan variables de entorno: ${faltan[*]}" >&2; exit 2; fi

# --single-transaction: si algo falla, no queda nada a medias
psql --no-psqlrc --quiet --single-transaction \
  -v ON_ERROR_STOP=1 \
  -v permitir_rechazos="${PERMITIR_RECHAZOS:-0}" \
  -v hasta="${HASTA_MIGRACION:-2}" \
  -v pw_admin="$FARMACIA_ADMIN_PASSWORD" -v pw_app="$FARMACIA_APP_PASSWORD" -v pw_consulta="$FARMACIA_CONSULTA_PASSWORD" \
  -f poblar/cargar.sql
