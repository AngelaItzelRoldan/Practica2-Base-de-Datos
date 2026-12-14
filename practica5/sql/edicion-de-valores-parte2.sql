-- edicion-de-valores-parte2.sql (2.4, continuacion): INSERT ... SELECT, UPDATE con otra tabla, UPDATE con CASE,
-- DELETE con subconsulta y borrado logico. Todo dentro de BEGIN ... ROLLBACK para no alterar la base.
\echo '=== E8 INSERT ... SELECT: copiar a una tabla de respaldo los productos de una categoria'
BEGIN;
CREATE TEMP TABLE respaldo_producto (LIKE producto);
INSERT INTO respaldo_producto SELECT * FROM producto WHERE categoria_id = (SELECT id FROM categoria WHERE nombre = 'Analgesia');
SELECT count(*) AS filas_copiadas FROM respaldo_producto;
ROLLBACK;

\echo '=== E9 UPDATE que depende de otra tabla (UPDATE ... FROM): bajar 5 % el precio de los productos de un fabricante'
BEGIN;
SELECT f.id AS fab FROM fabricante f JOIN producto p ON p.fabricante_id = f.id GROUP BY f.id ORDER BY count(*) DESC LIMIT 1 \gset
SELECT count(*) AS productos, round(avg(precioventa), 2) AS precio_promedio_antes FROM producto WHERE fabricante_id = :fab;
UPDATE producto p SET precioventa = round(p.precioventa * 0.95, 2) FROM fabricante f WHERE f.id = p.fabricante_id AND f.id = :fab;
SELECT round(avg(precioventa), 2) AS precio_promedio_despues FROM producto WHERE fabricante_id = :fab;
ROLLBACK;

\echo '=== E10 UPDATE con CASE: clasificar los lotes segun su caducidad'
BEGIN;
UPDATE lote SET estado = CASE
    WHEN disponibles = 0 THEN 'AGOTADO'
    WHEN fechacaducidad < DATE '2026-10-30' THEN 'VENCIDO'
    ELSE 'DISPONIBLE' END;
SELECT estado, count(*) FROM lote GROUP BY estado ORDER BY estado;
ROLLBACK;

\echo '=== E11 DELETE con subconsulta: borrar las compras ANULADAS que no tienen lotes'
BEGIN;
SELECT count(*) AS anuladas_antes FROM compra WHERE estado = 'ANULADA';
DELETE FROM compra WHERE estado = 'ANULADA' AND id NOT IN (SELECT compra_id FROM lote WHERE compra_id IS NOT NULL);
SELECT count(*) AS anuladas_despues FROM compra WHERE estado = 'ANULADA';
ROLLBACK;

\echo '=== E12 Borrado fisico rechazado: un producto con ventas no se puede borrar (RESTRICT)'
DELETE FROM producto WHERE id = (SELECT producto_id FROM detalle_venta LIMIT 1);

\echo '=== E13 Borrado logico: en vez de borrar, el producto se marca INACTIVO y conserva su historial'
BEGIN;
UPDATE producto SET estado = 'INACTIVO' WHERE id = (SELECT producto_id FROM detalle_venta LIMIT 1) RETURNING id, nombre, estado;
SELECT count(*) AS lineas_de_venta_intactas FROM detalle_venta WHERE producto_id = (SELECT producto_id FROM detalle_venta LIMIT 1);
ROLLBACK;
