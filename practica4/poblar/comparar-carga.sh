#!/usr/bin/env bash
# Compara tiempos: N filas con un INSERT por fila (en una transaccion) frente a un solo COPY.
# Usa una tabla temporal con la misma estructura y restricciones que detalle_venta; no toca los datos.
# Uso: N=100000 ./poblar/comparar-carga.sh     (requiere PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE)
set -euo pipefail
N="${N:-100000}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
python3 -I - "$N" "$tmp" <<'PY'
import sys
n, d = int(sys.argv[1]), sys.argv[2]
with open(f"{d}/filas.csv", "w") as c, open(f"{d}/inserts.sql", "w") as s:
    s.write("CREATE TEMP TABLE t_insert (LIKE detalle_venta INCLUDING ALL);\nBEGIN;\n")
    for i in range(1, n + 1):
        c.write(f"{i},1,{1 + i % 3},25.50,0\n")
        s.write(f"INSERT INTO t_insert (venta_id, producto_id, cantidad, preciounitario, descuento) VALUES ({i},1,{1 + i % 3},25.50,0);\n")
    s.write("COMMIT;\n")
PY
# las tablas temporales sin FK: se copia solo la estructura de columnas y las restricciones CHECK/PK
t0=$(date +%s.%N)
psql --no-psqlrc -q -v ON_ERROR_STOP=1 -f "$tmp/inserts.sql" >/dev/null
t1=$(date +%s.%N)
psql --no-psqlrc -q -v ON_ERROR_STOP=1 <<SQL >/dev/null
CREATE TEMP TABLE t_copy (LIKE detalle_venta INCLUDING ALL);
\copy t_copy FROM '$tmp/filas.csv' WITH (FORMAT csv)
SQL
t2=$(date +%s.%N)
printf 'filas: %s\nINSERT fila por fila : %.2f s\nCOPY                  : %.2f s\n' "$N" "$(echo "$t1 - $t0" | bc)" "$(echo "$t2 - $t1" | bc)"
