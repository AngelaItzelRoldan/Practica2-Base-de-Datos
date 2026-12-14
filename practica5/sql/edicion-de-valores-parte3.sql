-- edicion-de-valores-parte3.sql (2.4, puntos 1, 4 y 5): insercion que resuelve "ya existe", transaccion con
-- SAVEPOINT y COMMIT sobre varias tablas, y transaccion que falla a la mitad.
\echo '=== E14 INSERT que resuelve el caso "el renglon ya existe": se vuelve a registrar un fabricante que ya esta (nombre UNIQUE)'
BEGIN;
SELECT nombre AS fab_nombre FROM fabricante WHERE id = 2 \gset
SELECT id, nombre, correo FROM fabricante WHERE id = 2;
\echo '--- sin ON CONFLICT: error'
INSERT INTO fabricante (nombre, correo) VALUES (:'fab_nombre', 'contacto@laboratorio.com');
ROLLBACK;
BEGIN;
\echo '--- ON CONFLICT DO NOTHING: se ignora el duplicado'
INSERT INTO fabricante (nombre, correo) VALUES (:'fab_nombre', 'contacto@laboratorio.com') ON CONFLICT (nombre) DO NOTHING;
\echo '--- ON CONFLICT DO UPDATE: el renglon existente se actualiza con el dato nuevo'
INSERT INTO fabricante (nombre, correo) VALUES (:'fab_nombre', 'contacto@laboratorio.com')
  ON CONFLICT (nombre) DO UPDATE SET correo = EXCLUDED.correo RETURNING id, nombre, correo;
SELECT count(*) AS fabricantes_con_ese_nombre FROM fabricante WHERE nombre = :'fab_nombre';
ROLLBACK;

\echo '=== E15 Venta en tres tablas: venta + lineas + descuento de stock, con SAVEPOINT, reversion parcial y COMMIT'
SELECT producto_id AS p1, numerolote AS l1, disponibles AS d1 FROM lote WHERE disponibles >= 10 AND estado = 'DISPONIBLE' ORDER BY producto_id LIMIT 1 \gset
SELECT producto_id AS p2 FROM lote WHERE disponibles >= 10 AND estado = 'DISPONIBLE' AND producto_id <> :p1 ORDER BY producto_id LIMIT 1 \gset
SELECT precioventa AS pr1 FROM producto WHERE id = :p1 \gset
SELECT precioventa AS pr2 FROM producto WHERE id = :p2 \gset
SELECT count(*) AS ventas_antes FROM venta;
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 18:00', :pr1 * 2, :pr1 * 2, 'TARJETA') RETURNING id AS vnueva \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:vnueva, :p1, 2, :pr1);
UPDATE lote SET disponibles = disponibles - 2 WHERE producto_id = :p1 AND numerolote = :'l1';
SAVEPOINT antes_del_segundo_producto;
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:vnueva, :p2, 1, :pr2);
\echo '--- el cliente se arrepiente del segundo producto: reversion parcial'
ROLLBACK TO SAVEPOINT antes_del_segundo_producto;
SELECT venta_id, producto_id, cantidad FROM detalle_venta WHERE venta_id = :vnueva;
COMMIT;
\echo '--- despues del COMMIT la venta queda en la base'
SELECT (SELECT count(*) FROM venta) AS ventas_despues, (SELECT disponibles FROM lote WHERE producto_id = :p1 AND numerolote = :'l1') AS stock_del_lote, :d1 AS stock_antes;
\echo '--- limpieza para dejar los datos como estaban'
DELETE FROM venta WHERE id = :vnueva;
UPDATE lote SET disponibles = :d1 WHERE producto_id = :p1 AND numerolote = :'l1';

\echo '=== E16 Transaccion que falla a la mitad por violar una restriccion: la base queda como estaba'
SELECT (SELECT count(*) FROM venta) AS ventas_antes, (SELECT count(*) FROM detalle_venta) AS lineas_antes, (SELECT sum(disponibles) FROM lote WHERE producto_id = :p1 AND numerolote = :'l1') AS stock_antes;
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 18:30', :pr1, :pr1, 'EFECTIVO') RETURNING id AS vmala \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:vmala, :p1, 1, :pr1);
UPDATE lote SET disponibles = disponibles - 1000000 WHERE producto_id = :p1 AND numerolote = :'l1';
\echo '--- todo lo siguiente hasta el ROLLBACK es ignorado por el gestor (transaccion abortada)'
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:vmala, :p2, 1, :pr2);
ROLLBACK;
SELECT (SELECT count(*) FROM venta) AS ventas_despues, (SELECT count(*) FROM detalle_venta) AS lineas_despues, (SELECT sum(disponibles) FROM lote WHERE producto_id = :p1 AND numerolote = :'l1') AS stock_despues;
