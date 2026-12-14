-- cargar.sql: lo ejecuta cargar.sh dentro de UNA transaccion (todo o nada).
-- Variables: permitir_rechazos (0/1), hasta (0 = solo 000; 2 = 000, 001 y 002), pw_*, DBNAME
\set ON_ERROR_STOP on
\timing off

-- 0. Estado limpio: el script se puede repetir cuantas veces se quiera y deja la base igual
DROP SCHEMA public CASCADE;
CREATE SCHEMA public;

-- 1. Esquema y migraciones, en orden
\i migraciones/000-esquema.sql
\if :{?hasta} \else \set hasta 2 \endif
SELECT :hasta >= 1 AS aplicar_001 \gset
\if :aplicar_001
  \i migraciones/001-dominios.sql
\endif
SELECT :hasta >= 2 AS aplicar_002 \gset
\if :aplicar_002
  \i migraciones/002-referencias.sql
\endif

-- 2. Control de lo cargado y de lo rechazado
CREATE TEMP TABLE resumen (orden serial, tabla text, leidas int, insertadas int, rechazadas int);
CREATE TEMP TABLE rechazos (tabla text, fila jsonb, restriccion text, mensaje text);

-- Tabla de paso: mismas columnas que la real, pero los textos (VARCHAR y dominios) como TEXT y sin restricciones,
-- para que un valor demasiado largo o invalido se cuente como fila rechazada y no tumbe toda la lectura.
CREATE FUNCTION pg_temp.crear_stg(p_tabla text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE cols text;
BEGIN
  SELECT string_agg(format('%I %s', a.attname, CASE WHEN t.typcategory = 'S' THEN 'text' ELSE format_type(a.atttypid, a.atttypmod) END), ', ' ORDER BY a.attnum)
    INTO cols
    FROM pg_attribute a JOIN pg_type t ON t.oid = a.atttypid
   WHERE a.attrelid = ('public.' || p_tabla)::regclass AND a.attnum > 0 AND NOT a.attisdropped;
  EXECUTE format('CREATE TEMP TABLE %I (%s)', 'stg_' || p_tabla, cols);
END $$;

-- Inserta fila por fila desde una tabla de paso; si una fila rompe una restriccion (clase SQLSTATE 23) la
-- (o un valor demasiado largo o de tipo invalido, clase 22) la registra en rechazos y sigue; cualquier otro error aborta todo.
CREATE FUNCTION pg_temp.cargar_tabla(p_tabla text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE r record; ok int := 0; mal int := 0; c text; m text;
BEGIN
  FOR r IN EXECUTE format('SELECT * FROM pg_temp.%I', 'stg_' || p_tabla) LOOP
    BEGIN
      EXECUTE format('INSERT INTO public.%I SELECT * FROM jsonb_populate_record(NULL::public.%I, $1)', p_tabla, p_tabla) USING to_jsonb(r);
      ok := ok + 1;
    EXCEPTION WHEN OTHERS THEN
      IF left(SQLSTATE, 2) NOT IN ('22', '23') THEN RAISE; END IF;
      GET STACKED DIAGNOSTICS c = CONSTRAINT_NAME, m = MESSAGE_TEXT;
      INSERT INTO pg_temp.rechazos VALUES (p_tabla, to_jsonb(r), COALESCE(NULLIF(c, ''), 'dato invalido (SQLSTATE ' || SQLSTATE || ')'), m);
      mal := mal + 1;
    END;
  END LOOP;
  INSERT INTO pg_temp.resumen (tabla, leidas, insertadas, rechazadas) VALUES (p_tabla, ok + mal, ok, mal);
END $$;

-- 3. Carga en orden de dependencias (padres antes que hijos)
SELECT pg_temp.crear_stg('categoria');     \copy stg_categoria     FROM 'datos/limpio/categoria.csv'     WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('categoria');
SELECT pg_temp.crear_stg('fabricante');    \copy stg_fabricante    FROM 'datos/limpio/fabricante.csv'    WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('fabricante');
SELECT pg_temp.crear_stg('producto');      \copy stg_producto      FROM 'datos/limpio/producto.csv'      WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('producto');
SELECT pg_temp.crear_stg('medicamento');   \copy stg_medicamento   FROM 'datos/limpio/medicamento.csv'   WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('medicamento');
SELECT pg_temp.crear_stg('otro_producto'); \copy stg_otro_producto FROM 'datos/limpio/otro_producto.csv' WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('otro_producto');
SELECT pg_temp.crear_stg('compra');        \copy stg_compra        FROM 'datos/limpio/compra.csv'        WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('compra');
SELECT pg_temp.crear_stg('detalle_compra'); \copy stg_detalle_compra FROM 'datos/limpio/detalle_compra.csv' WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('detalle_compra');
SELECT pg_temp.crear_stg('lote');          \copy stg_lote          FROM 'datos/limpio/lote.csv'          WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('lote');
SELECT pg_temp.crear_stg('venta');         \copy stg_venta         FROM 'datos/limpio/venta.csv'         WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('venta');
SELECT pg_temp.crear_stg('detalle_venta'); \copy stg_detalle_venta FROM 'datos/limpio/detalle_venta.csv' WITH (FORMAT csv, HEADER true)
SELECT pg_temp.cargar_tabla('detalle_venta');

-- Las columnas IDENTITY recibieron ids explicitos: se alinea la secuencia para que los INSERT futuros no choquen
SELECT setval(pg_get_serial_sequence('public.categoria', 'id'),  (SELECT max(id) FROM public.categoria));
SELECT setval(pg_get_serial_sequence('public.fabricante', 'id'), (SELECT max(id) FROM public.fabricante));
SELECT setval(pg_get_serial_sequence('public.producto', 'id'),   (SELECT max(id) FROM public.producto));
SELECT setval(pg_get_serial_sequence('public.compra', 'id'),     (SELECT max(id) FROM public.compra));
SELECT setval(pg_get_serial_sequence('public.venta', 'id'),      (SELECT max(id) FROM public.venta));

-- 4. Permisos (roles y GRANT)
\i permisos.sql

-- 5. Informe
\echo
\echo '=== Informe de carga ==='
SELECT tabla, leidas, insertadas, rechazadas FROM resumen ORDER BY orden;
SELECT sum(leidas) AS leidas, sum(insertadas) AS insertadas, sum(rechazadas) AS rechazadas FROM resumen;
\echo '--- Rechazos por restriccion ---'
SELECT tabla, restriccion, count(*) AS filas FROM rechazos GROUP BY 1, 2 ORDER BY 1, 2;
\copy (SELECT tabla, restriccion, mensaje, fila::text FROM rechazos ORDER BY 1, 2) TO 'datos/rechazos.csv' WITH (FORMAT csv, HEADER true)

-- 6. Todo o nada: con rechazos y sin permiso expreso, se deshace todo
SELECT (SELECT count(*) FROM rechazos) > 0 AND :permitir_rechazos = 0 AS abortar \gset
\if :abortar
  \echo 'HAY FILAS RECHAZADAS: se deshace toda la carga (use permitir_rechazos=1 para cargar solo las validas).'
  DO $$ BEGIN RAISE EXCEPTION 'carga cancelada por filas rechazadas'; END $$;
\endif
