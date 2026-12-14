\set ON_ERROR_STOP on
\connect postgres
DROP DATABASE IF EXISTS farmacia_911;
CREATE DATABASE farmacia_911;
\connect farmacia_911
\i migraciones/000-esquema.sql
\i migraciones/001-dominios.sql
\i migraciones/002-referencias.sql
\i base/carga.sql
CREATE TABLE mediciones AS SELECT i AS id, ((i-1)%490)+1 AS producto_id, 'REF-'||i AS referencia, (i%20)+1 AS cantidad FROM generate_series(1,150000) i;
ANALYZE mediciones;
\pset format unaligned
\pset tuples_only on
\o evidencias/antes.json
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) SELECT * FROM mediciones WHERE referencia='REF-85000';
\o
\i migraciones/003-indice.sql
ANALYZE mediciones;
\o evidencias/despues.json
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) SELECT * FROM mediciones WHERE referencia='REF-85000';
\o evidencias/sin-uso.json
EXPLAIN (ANALYZE, FORMAT JSON) SELECT count(*) FROM mediciones WHERE cantidad=8;
\o evidencias/bytes.txt
SELECT pg_relation_size('idx_referencia');
\o
BEGIN;
\o evidencias/insercion.json
EXPLAIN (ANALYZE, FORMAT JSON) INSERT INTO mediciones SELECT i,1,'REF-'||i,5 FROM generate_series(150001,160000) i;
\o
ROLLBACK;
\pset tuples_only off
\pset format aligned
