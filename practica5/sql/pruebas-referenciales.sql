-- pruebas-referenciales.sql (2.3): cada llave foranea se prueba con un caso rechazado y uno permitido.
-- Se ejecuta con: psql -a -f practica5/sql/pruebas-referenciales.sql
-- Los casos que modifican datos van dentro de BEGIN ... ROLLBACK para no alterar la base poblada.

-- Datos de apoyo: una venta con lineas, un producto con lotes y una compra con lotes
SELECT venta_id AS v FROM detalle_venta GROUP BY venta_id HAVING count(*) >= 2 ORDER BY venta_id LIMIT 1 \gset
SELECT l.compra_id AS c, l.producto_id AS pl FROM lote l WHERE l.compra_id IS NOT NULL ORDER BY l.compra_id LIMIT 1 \gset
SELECT id AS c2 FROM compra WHERE id NOT IN (SELECT compra_id FROM detalle_compra WHERE producto_id = :pl) ORDER BY id LIMIT 1 \gset
SELECT id AS cat FROM categoria WHERE id IN (SELECT categoria_id FROM producto) ORDER BY id LIMIT 1 \gset
SELECT id AS fab FROM fabricante WHERE id IN (SELECT fabricante_id FROM producto) ORDER BY id LIMIT 1 \gset

\echo '=== R1 INSERT hijo sin padre: detalle_venta con venta inexistente (fk_dventa_venta)'
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (999999, 1, 1, 10);

\echo '=== R2 INSERT hijo sin padre: producto con categoria inexistente (fk_producto_categoria)'
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba R2', 'Caja', 10, 999, 1);

\echo '=== R3 DELETE padre con hijos (RESTRICT): borrar una categoria con productos'
DELETE FROM categoria WHERE id = :cat;

\echo '=== R4 DELETE padre con hijos (RESTRICT): borrar un fabricante con productos'
DELETE FROM fabricante WHERE id = :fab;

\echo '=== R5 DELETE padre con historial (RESTRICT): borrar un producto con lotes y ventas'
DELETE FROM producto WHERE id = :pl;

\echo '=== R6 DELETE en CASCADE: borrar una venta borra sus lineas'
BEGIN;
SELECT (SELECT count(*) FROM detalle_venta WHERE venta_id = :v) AS lineas_antes;
DELETE FROM venta WHERE id = :v;
SELECT (SELECT count(*) FROM detalle_venta WHERE venta_id = :v) AS lineas_despues;
ROLLBACK;

\echo '=== R7 UPDATE en CASCADE: cambiar el id de una categoria actualiza sus productos'
BEGIN;
SELECT count(*) AS productos_con_categoria_antes FROM producto WHERE categoria_id = :cat;
UPDATE categoria SET id = 5000 WHERE id = :cat;
SELECT count(*) AS productos_con_categoria_5000 FROM producto WHERE categoria_id = 5000;
ROLLBACK;

\echo '=== R8 Borrar una compra que ya origino lotes: CASCADE a detalle_compra, pero RESTRICT de lote lo impide'
DELETE FROM compra WHERE id = :c;

\echo '=== R9 Llave compuesta: lote que cita una compra en la que ese producto no esta (fk_lote_dcompra)'
INSERT INTO lote (producto_id, numerolote, compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (:pl, 'LOTE-R9', :c2, '2026-01-01', '2027-01-01', 5, 5);

\echo '=== R10 Llave compuesta con NULL: lote sin compra (inventario inicial) SI se permite'
BEGIN;
INSERT INTO lote (producto_id, numerolote, compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (:pl, 'LOTE-R10', NULL, '2026-01-01', '2027-01-01', 5, 5) RETURNING producto_id, numerolote, compra_id;
ROLLBACK;

\echo '=== R11 Especializacion disjunta: un otro_producto no puede ser tambien medicamento'
INSERT INTO medicamento (producto_id, principioactivo) SELECT producto_id, 'Prueba' FROM otro_producto LIMIT 1;

\echo '=== R12 Especializacion total: producto sin subtipo se rechaza al COMMIT (restriccion diferida)'
BEGIN;
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba R12', 'Caja', 10, 1, 1);
COMMIT;

\echo '=== R13 Especializacion total cumplida: producto y medicamento en la misma transaccion SI pasa; luego DELETE producto -> CASCADE a medicamento'
BEGIN;
INSERT INTO producto (id, nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES (900001, 'Prueba R13', 'Caja', 10, 1, 1);
INSERT INTO medicamento (producto_id, principioactivo) VALUES (900001, 'Prueba');
SELECT count(*) AS medicamentos_antes FROM medicamento WHERE producto_id = 900001;
DELETE FROM producto WHERE id = 900001;
SELECT count(*) AS medicamentos_despues FROM medicamento WHERE producto_id = 900001;
COMMIT;
