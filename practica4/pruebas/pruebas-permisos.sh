#!/usr/bin/env bash
# Prueba los permisos de los tres roles. Requiere las mismas variables que cargar.sh (host, puerto, base y
# las tres contrasenas de rol). Cada orden muestra lo que responde el gestor.
set -uo pipefail
: "${PGHOST:?}" "${PGPORT:?}" "${PGDATABASE:?}" "${FARMACIA_APP_PASSWORD:?}" "${FARMACIA_CONSULTA_PASSWORD:?}" "${FARMACIA_ADMIN_PASSWORD:?}"
como() { # como <rol> <contrasena> <sql>
  echo "--- [$1] $3"
  PGUSER="$1" PGPASSWORD="$2" psql --no-psqlrc -qAt -c "$3" 2>&1 | sed 's/^/    /'
}
C=farmacia_consulta; CP=$FARMACIA_CONSULTA_PASSWORD
A=farmacia_app;      AP=$FARMACIA_APP_PASSWORD
D=farmacia_admin;    DP=$FARMACIA_ADMIN_PASSWORD
echo "=== consulta: leer si, escribir no"
como $C $CP "SELECT count(*) FROM producto;"
como $C $CP "INSERT INTO categoria (nombre) VALUES ('X');"
como $C $CP "UPDATE producto SET precioventa = 1 WHERE id = 1;"
como $C $CP "DELETE FROM venta WHERE id = 1;"
echo "=== app: leer todo, escribir solo ventas/compras/lotes"
como $A $AP "SELECT count(*) FROM otro_producto;"
como $A $AP "BEGIN; INSERT INTO venta (subtotal, total) VALUES (10, 10) RETURNING id; ROLLBACK;"
como $A $AP "UPDATE lote SET disponibles = disponibles WHERE producto_id = 1;"
como $A $AP "UPDATE producto SET precioventa = 1 WHERE id = 1;"
como $A $AP "INSERT INTO fabricante (nombre) VALUES ('Lab X');"
como $A $AP "DELETE FROM venta WHERE id = 1;"
como $A $AP "DROP TABLE venta;"
echo "=== admin: todo (se usa una transaccion que se deshace)"
como $D $DP "BEGIN; INSERT INTO categoria (nombre) VALUES ('Prueba admin'); DELETE FROM categoria WHERE nombre = 'Prueba admin'; ROLLBACK;"
