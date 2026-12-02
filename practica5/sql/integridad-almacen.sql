-- integridad-almacen.sql (2.5). Se ejecuta en la base del almacen (data_warehouse):
--   docker exec -i data_warehouse_cdmx psql -U postgres -d data_warehouse < practica5/sql/integridad-almacen.sql
\echo '=== 2.5.1 Tablas, filas y granularidad'
SELECT 'fact_consumo_agua' AS tabla, count(*) AS filas FROM fact_consumo_agua UNION ALL SELECT 'fact_clima', count(*) FROM fact_clima
UNION ALL SELECT 'dim_tiempo', count(*) FROM dim_tiempo UNION ALL SELECT 'dim_ubicacion', count(*) FROM dim_ubicacion
UNION ALL SELECT 'dim_indice_des', count(*) FROM dim_indice_des UNION ALL SELECT 'dim_ubicacion_adyacencia', count(*) FROM dim_ubicacion_adyacencia;
\echo '--- fechas distintas, ubicaciones distintas y filas por (ubicacion, fecha, nivel)'
SELECT count(DISTINCT id_tiempo) AS fechas, count(DISTINCT id_ubicacion) AS ubicaciones, count(*) AS filas,
       (SELECT count(*) FROM (SELECT 1 FROM fact_consumo_agua GROUP BY id_ubicacion, id_tiempo, id_indice_des HAVING count(*) > 1) x) AS grupos_ubic_fecha_nivel_con_varias_filas,
       (SELECT max(n) FROM (SELECT count(*) AS n FROM fact_consumo_agua GROUP BY id_ubicacion, id_tiempo, id_indice_des) y) AS maximo_filas_en_un_grupo
FROM fact_consumo_agua;
\echo '--- filas totalmente iguales (todas las medidas)'
SELECT count(*) AS filas, count(*) - count(DISTINCT (id_ubicacion, id_tiempo, id_indice_des, consumo_total_mixto, consumo_prom_dom, consumo_total_dom, consumo_prom_mixto, consumo_total, consumo_prom, consumo_prom_no_dom, consumo_total_no_dom)) AS filas_repetidas_exactas FROM fact_consumo_agua;
\echo '--- ejemplo: una colonia y un bimestre con muchas filas'
SELECT u.alcaldia, u.colonia, f.id_tiempo, f.id_indice_des, f.consumo_total FROM fact_consumo_agua f JOIN dim_ubicacion u USING (id_ubicacion)
WHERE (f.id_ubicacion, f.id_tiempo) = (SELECT id_ubicacion, id_tiempo FROM fact_consumo_agua GROUP BY 1, 2 ORDER BY count(*) DESC, 1, 2 LIMIT 1) ORDER BY consumo_total LIMIT 6;

\echo '=== 2.5.2 Llaves foraneas declaradas (p = primaria, f = foranea, u = unica)'
SELECT conrelid::regclass AS tabla, conname, contype FROM pg_constraint WHERE connamespace = 'public'::regnamespace ORDER BY 1, 3, 2;
\echo '--- tablas sin ninguna restriccion'
SELECT c.relname AS tabla FROM pg_class c WHERE c.relkind = 'r' AND c.relnamespace = 'public'::regnamespace
  AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = c.oid);
\echo '--- huerfanos: hechos que apuntan a una dimension que no existe (esperado 0)'
SELECT
  (SELECT count(*) FROM fact_consumo_agua f LEFT JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion WHERE u.id_ubicacion IS NULL) AS consumo_sin_ubicacion,
  (SELECT count(*) FROM fact_consumo_agua f LEFT JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo WHERE t.id_tiempo IS NULL) AS consumo_sin_tiempo,
  (SELECT count(*) FROM fact_consumo_agua f LEFT JOIN dim_indice_des d ON d.id_indice_des = f.id_indice_des WHERE d.id_indice_des IS NULL) AS consumo_sin_indice,
  (SELECT count(*) FROM fact_clima f LEFT JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo WHERE t.id_tiempo IS NULL) AS clima_sin_tiempo;
\echo '--- hechos con llave vacia (una FK acepta NULL si la columna no es NOT NULL)'
SELECT count(*) FILTER (WHERE id_tiempo IS NULL) AS sin_tiempo, count(*) FILTER (WHERE id_ubicacion IS NULL) AS sin_ubicacion,
       count(*) FILTER (WHERE id_indice_des IS NULL) AS sin_indice FROM fact_consumo_agua;
\echo '--- huerfanos en la tabla sin llaves: adyacencias que apuntan a una ubicacion que no existe'
SELECT (SELECT count(*) FROM dim_ubicacion_adyacencia a LEFT JOIN dim_ubicacion u ON u.id_ubicacion = a.id_origen WHERE u.id_ubicacion IS NULL) AS origen_inexistente,
       (SELECT count(*) FROM dim_ubicacion_adyacencia a LEFT JOIN dim_ubicacion u ON u.id_ubicacion = a.id_vecino WHERE u.id_ubicacion IS NULL) AS vecino_inexistente;

\echo '=== 2.5.3 Llaves foraneas agregadas en una COPIA de la tabla que no las tiene (dim_ubicacion_adyacencia)'
BEGIN;
CREATE TABLE ady_copia AS TABLE dim_ubicacion_adyacencia;  -- copia normal (una temporal no puede referenciar tablas permanentes)
ALTER TABLE ady_copia ADD CONSTRAINT fk_ady_origen FOREIGN KEY (id_origen) REFERENCES dim_ubicacion (id_ubicacion);
ALTER TABLE ady_copia ADD CONSTRAINT fk_ady_vecino FOREIGN KEY (id_vecino) REFERENCES dim_ubicacion (id_ubicacion);
\echo '--- las dos llaves se agregaron sin error: los datos las cumplen. Prueba de que funcionan:'
INSERT INTO ady_copia (id_origen, id_vecino, distancia_km) VALUES (999999, 1, 1.5);
ROLLBACK;  -- la copia desaparece y la base queda intacta
\echo '--- consecuencia en la carga: una fila del archivo sin colonia no encuentra su ubicacion (el JOIN la descarta en silencio)'
SELECT 71102 AS filas_del_archivo, count(*) AS filas_en_hechos, 71102 - count(*) AS filas_perdidas_en_la_carga FROM fact_consumo_agua;
