#!/usr/bin/env bash
# Carga repetible del almacen asignado (agua CDMX) usando los scripts del repositorio del proyecto.
# Una sola orden, todo o nada, con conteos de insertadas y rechazadas, sin credenciales (variables de entorno).
#   REPO_AGUA=/ruta/a/Data_Warehouse_IJCOPI/warehouse  PGHOST=localhost PGPORT=5434 PGUSER=postgres \
#   PGPASSWORD=... PGDATABASE=data_warehouse  ./cargar-agua.sh
# Rechazada = fila de staging que no encuentra su dimension (el JOIN de 3_fact.sql la descarta).
set -euo pipefail
: "${REPO_AGUA:?ruta a la carpeta warehouse del proyecto}" "${PGHOST:?}" "${PGPORT:?}" "${PGUSER:?}" "${PGPASSWORD:?}" "${PGDATABASE:?}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# 1_copy.sql usa COPY del servidor con una ruta dentro del contenedor; aqui se cambia a \copy del cliente
sed -E "s#^COPY (\w+)#\\\\copy \1#; s#'/docker-entrypoint-initdb.d/data/#'$REPO_AGUA/data/#" "$REPO_AGUA/etl/1_copy.sql" \
  | tr '\n' ' ' | sed -E 's#\\copy#\n\\copy#g; s#; *#\n#g' | sed '/^ *$/d' > "$tmp/copy.sql" || true
psql --no-psqlrc -q --single-transaction -v ON_ERROR_STOP=1 <<SQL
\echo '== 0. estado limpio'
DROP SCHEMA public CASCADE; CREATE SCHEMA public;
\i $REPO_AGUA/ddl/0_schema.sql
\echo '== 1. carga a staging (COPY del cliente)'
\i $tmp/copy.sql
SELECT 'staging_consumo' AS tabla, count(*) AS leidas FROM staging_consumo UNION ALL SELECT 'staging_clima', count(*) FROM staging_clima;
SELECT count(*) AS dias_clima FROM (SELECT DISTINCT date(fecha_hora) FROM staging_clima) d \gset
SELECT count(*) AS filas_consumo FROM staging_consumo \gset
\echo '== 2. dimensiones'
\i $REPO_AGUA/etl/2_dim.sql
\i $REPO_AGUA/etl/2_geo.sql
\echo '== 3. hechos'
\i $REPO_AGUA/etl/3_fact.sql
\echo '== Informe'
SELECT 'dim_tiempo' AS tabla, count(*) AS filas FROM dim_tiempo UNION ALL SELECT 'dim_ubicacion', count(*) FROM dim_ubicacion
UNION ALL SELECT 'dim_indice_des', count(*) FROM dim_indice_des UNION ALL SELECT 'fact_consumo_agua', count(*) FROM fact_consumo_agua
UNION ALL SELECT 'fact_clima', count(*) FROM fact_clima;
SELECT :filas_consumo AS consumo_leidas, (SELECT count(*) FROM fact_consumo_agua) AS consumo_insertadas,
       :filas_consumo - (SELECT count(*) FROM fact_consumo_agua) AS consumo_rechazadas;
SELECT :dias_clima AS clima_dias_leidos, (SELECT count(*) FROM fact_clima) AS clima_dias_insertados,
       :dias_clima - (SELECT count(*) FROM fact_clima) AS clima_dias_rechazados;
SQL
