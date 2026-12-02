-- edicion-de-valores.sql (2.4): UPDATE, transacciones, ROLLBACK y SAVEPOINT sobre la base poblada.
-- Se ejecuta con: psql -a -f practica5/sql/edicion-de-valores.sql
SELECT id AS p, precioventa AS precio FROM producto ORDER BY id LIMIT 1 \gset
SELECT producto_id AS lp, numerolote AS ln, disponibles AS disp FROM lote WHERE disponibles >= 5 ORDER BY producto_id LIMIT 1 \gset

\echo '=== E1 UPDATE simple con WHERE: subir 10 % el precio de un producto'
BEGIN;
SELECT id, nombre, precioventa FROM producto WHERE id = :p;
UPDATE producto SET precioventa = round(precioventa * 1.10, 2) WHERE id = :p;
SELECT id, nombre, precioventa FROM producto WHERE id = :p;
ROLLBACK;

\echo '=== E2 UPDATE rechazado por restriccion: dejar el precio en negativo'
UPDATE producto SET precioventa = -5 WHERE id = :p;

\echo '=== E3 UPDATE que cambia una llave en una tabla referenciada: se prueba en R7 (CASCADE)'

\echo '=== E4 Transaccion con ROLLBACK: una venta con su linea se deshace completa'
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:00', 100, 100, 'EFECTIVO') RETURNING id AS venta_nueva \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta_nueva, :p, 2, 50);
SELECT (SELECT count(*) FROM venta WHERE id = :venta_nueva) AS ventas, (SELECT count(*) FROM detalle_venta WHERE venta_id = :venta_nueva) AS lineas;
ROLLBACK;
SELECT (SELECT count(*) FROM venta WHERE id = :venta_nueva) AS ventas_tras_rollback, (SELECT count(*) FROM detalle_venta WHERE venta_id = :venta_nueva) AS lineas_tras_rollback;

\echo '=== E5 Todo o nada: la segunda linea falla (producto inexistente) y toda la venta debe deshacerse'
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:05', 150, 150, 'TARJETA') RETURNING id AS venta5 \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta5, :p, 1, 50);
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta5, 999999, 1, 100);
ROLLBACK;
SELECT count(*) AS venta_queda_en_la_base FROM venta WHERE id = :venta5;

\echo '=== E6 SAVEPOINT: se descarta solo la linea mala y se conserva el resto de la transaccion (aqui se revierte al final para no alterar los datos)'
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:10', 50, 50, 'EFECTIVO') RETURNING id AS venta6 \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta6, :p, 1, 50);
SAVEPOINT antes_de_linea_mala;
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta6, 999999, 1, 10);
ROLLBACK TO SAVEPOINT antes_de_linea_mala;
SELECT venta_id, producto_id, cantidad FROM detalle_venta WHERE venta_id = :venta6;
ROLLBACK;

\echo '=== E7 Una operacion de varias tablas: descontar 3 piezas de un lote, y un descuento que dejaria el stock negativo'
BEGIN;
SELECT disponibles AS antes FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
UPDATE lote SET disponibles = disponibles - 3 WHERE producto_id = :lp AND numerolote = :'ln';
SELECT disponibles AS despues FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
\echo '--- intentar vender mas de lo disponible: disponibles quedaria negativo (ck_lote_cantidades)'
UPDATE lote SET disponibles = disponibles - 1000000 WHERE producto_id = :lp AND numerolote = :'ln';
ROLLBACK;
SELECT disponibles AS al_final FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
