-- restricciones-nuevas.sql (1.7.3): 3 restricciones de dominio para el almacen asignado, probadas sobre COPIAS
-- (el almacen original no se modifica). Se ejecuta en la base del almacen:
--   psql -a -f restricciones-nuevas.sql
\echo '=== Copias de trabajo'
CREATE TEMP TABLE fact_copia AS TABLE fact_consumo_agua;
CREATE TEMP TABLE ubic_copia AS TABLE dim_ubicacion;
CREATE TEMP TABLE indice_copia AS TABLE dim_indice_des;

\echo '=== R1 CHECK: el consumo total de agua no puede ser negativo (fact_consumo_agua.consumo_total)'
ALTER TABLE fact_copia ADD CONSTRAINT ck_consumo_no_negativo CHECK (consumo_total >= 0);
\echo '--- los datos existentes la cumplen (la restriccion se agrego sin error). Intento de violarla:'
INSERT INTO fact_copia (id_tiempo, id_ubicacion, id_indice_des, consumo_total) VALUES (1, 1, 1, -50);

\echo '=== R2 NOT NULL: toda ubicacion tiene colonia y alcaldia (dim_ubicacion)'
ALTER TABLE ubic_copia ALTER COLUMN colonia SET NOT NULL, ALTER COLUMN alcaldia SET NOT NULL;
\echo '--- los datos existentes la cumplen. Intento de violarla:'
INSERT INTO ubic_copia (alcaldia, colonia) VALUES ('Coyoacan', NULL);

\echo '=== R3 UNIQUE: cada nivel de desarrollo aparece una sola vez (dim_indice_des.indice_des)'
ALTER TABLE indice_copia ADD CONSTRAINT uq_indice_des UNIQUE (indice_des);
\echo '--- los datos existentes la cumplen (4 niveles distintos). Intento de violarla:'
INSERT INTO indice_copia (indice_des) VALUES ('ALTO');

\echo '=== Prueba de que una restriccion NO aplicable se detecta: UNIQUE (id_tiempo, id_ubicacion) en los hechos'
SELECT count(*) AS grupos_repetidos FROM (SELECT id_tiempo, id_ubicacion FROM fact_consumo_agua GROUP BY 1, 2 HAVING count(*) > 1) x;
