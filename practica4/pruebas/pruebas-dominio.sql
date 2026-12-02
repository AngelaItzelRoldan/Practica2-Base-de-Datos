-- pruebas-dominio.sql: 12 intentos de violar restricciones de dominio + 1 prueba de DEFAULT.
-- Se ejecuta con: psql -a -f pruebas/pruebas-dominio.sql   (sin ON_ERROR_STOP: cada error se muestra y sigue)
\echo '=== P1 NOT NULL: producto sin nombre'
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES (NULL, 'Caja con 10 Tabletas', 30, 1, 1);

\echo '=== P2 CHECK: nombre de solo espacios (ck_producto_nombre_no_vacio)'
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('   ', 'Caja con 10 Tabletas', 30, 1, 1);

\echo '=== P3 CHECK: precio cero (ck_producto_precio_pos)'
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba P3', 'Caja', 0, 1, 1);

\echo '=== P4 UNIQUE: fabricante con nombre repetido (uq_fabricante_nombre)'
INSERT INTO fabricante (nombre) SELECT nombre FROM fabricante WHERE id = 2;

\echo '=== P5 UNIQUE compuesta: mismo producto, presentacion y fabricante (uq_producto_nombre_pres_fab)'
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id)
SELECT nombre, presentacion, precioventa, categoria_id, fabricante_id FROM producto WHERE id = 1;

\echo '=== P6 CHECK de formato: correo sin arroba (ck_fabricante_correo)'
INSERT INTO fabricante (nombre, correo) VALUES ('Lab Prueba P6', 'contacto.labprueba.com');

\echo '=== P7 CHECK de formato: telefono con letras (ck_fabricante_telefono)'
INSERT INTO fabricante (nombre, telefono) VALUES ('Lab Prueba P7', '55-ABCD-1234');

\echo '=== P8 CHECK de formato: codigo postal de 4 digitos (ck_fabricante_cp)'
INSERT INTO fabricante (nombre, codigopostal) VALUES ('Lab Prueba P8', '1460');

\echo '=== P9 DOMINIO: estado fuera de ACTIVO/INACTIVO (d_estado)'
INSERT INTO categoria (nombre, estado) VALUES ('Categoria P9', 'EN_ESPERA');

\echo '=== P10 CHECK entre columnas: caducidad no posterior a fabricacion (ck_lote_fechas)'
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'LOTE-P10', '2026-06-01', '2026-05-01', 10, 10);

\echo '=== P11 CHECK entre columnas: disponibles mayores a lo recibido (ck_lote_cantidades)'
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'LOTE-P11', '2026-01-01', '2027-01-01', 10, 11);

\echo '=== P12 CHECK de formato: numero de lote en minusculas (ck_lote_numero)'
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'lote p12', '2026-01-01', '2027-01-01', 10, 10);

\echo '=== P13 CHECK aritmetico: total que no cuadra (ck_venta_total)'
INSERT INTO venta (fechahora, subtotal, descuento, impuesto, total, metodopago) VALUES ('2026-10-20 10:00', 100, 10, 0, 100, 'EFECTIVO');

\echo '=== P14 CHECK de lista: metodo de pago no permitido (ck_venta_pago)'
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-20 10:00', 100, 100, 'BITCOIN');

\echo '=== P15 CHECK entre columnas: descuento mayor al importe de la linea (ck_dventa_descuento)'
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario, descuento) VALUES (1, 999999, 1, 50, 60);

\echo '=== P16 TIPO: texto mas largo que la columna (codigopostal VARCHAR(15))'
INSERT INTO fabricante (nombre, codigopostal) VALUES ('Lab Prueba P16', '12345678901234567890');

\echo '=== P17 TIPO: fecha invalida'
INSERT INTO compra (fecha, subtotal, total) VALUES ('2026-13-45', 100, 100);

\echo '=== DEFAULT: venta sin fechahora, metodopago ni estado (deben llenarse solos)'
BEGIN;
INSERT INTO venta (subtotal, total) VALUES (100, 100) RETURNING id, fechahora IS NOT NULL AS tiene_fecha, metodopago, estado;
ROLLBACK;
