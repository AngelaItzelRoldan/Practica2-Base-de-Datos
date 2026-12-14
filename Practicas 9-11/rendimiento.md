# 3.3 · Medición pendiente de PostgreSQL

El comando principal reemplaza este archivo por el informe con planes completos, operadores, tiempos reales y tamaño. Se generan 150 000 movimientos de inventario y se busca una referencia única. El SQL y el orden de medición figuran en reconstruir.sql y migraciones/003-indice.sql.

```sql
ANALYZE mediciones;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM mediciones WHERE referencia='REF-85000';
CREATE INDEX idx_referencia ON mediciones(referencia);
ANALYZE mediciones;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM mediciones WHERE referencia='REF-85000';
EXPLAIN ANALYZE SELECT count(*) FROM mediciones WHERE cantidad=8;
SELECT pg_relation_size('idx_referencia');
```

La referencia es selectiva. El filtro por cantidad carece de una condición sobre la clave del índice. El cociente tiempo anterior / tiempo posterior mide la aceleración observada. El ensayo de inserción añade diez mil filas con EXPLAIN ANALYZE dentro de una transacción que se revierte.
