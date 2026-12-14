-- Carga académica nueva. Laboratorios, operaciones, precios e identidades son ficticios.
BEGIN;
INSERT INTO categoria (id, nombre, descripcion, estado) VALUES
(1, 'Analgésicos', NULL, 'ACTIVO'),
(2, 'Antihistamínicos', NULL, 'ACTIVO'),
(3, 'Digestivos', NULL, 'ACTIVO'),
(4, 'Dermatología', NULL, 'ACTIVO'),
(5, 'Vitaminas', NULL, 'ACTIVO'),
(6, 'Curación', NULL, 'ACTIVO'),
(7, 'Higiene', NULL, 'ACTIVO'),
(8, 'Accesorios', NULL, 'ACTIVO'),
(9, 'Protección', NULL, 'ACTIVO'),
(10, 'Cuidado personal', NULL, 'ACTIVO'),
(11, 'Antibióticos', NULL, 'ACTIVO'),
(12, 'Ortopedia', NULL, 'ACTIVO');
SELECT setval(pg_get_serial_sequence('categoria','id'), (SELECT max(id) FROM categoria));

INSERT INTO fabricante (id, nombre, correo, sitioweb, telefono, pais, estado, codigopostal) VALUES
(1, 'Proveedor académico 1', 'contacto1@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(2, 'Proveedor académico 2', 'contacto2@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(3, 'Proveedor académico 3', 'contacto3@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(4, 'Proveedor académico 4', 'contacto4@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(5, 'Proveedor académico 5', 'contacto5@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(6, 'Proveedor académico 6', 'contacto6@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(7, 'Proveedor académico 7', 'contacto7@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(8, 'Proveedor académico 8', 'contacto8@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(9, 'Proveedor académico 9', 'contacto9@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(10, 'Proveedor académico 10', 'contacto10@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(11, 'Proveedor académico 11', 'contacto11@example.org', NULL, NULL, 'México', 'ACTIVO', NULL),
(12, 'Proveedor académico 12', 'contacto12@example.org', NULL, NULL, 'México', 'ACTIVO', NULL);
SELECT setval(pg_get_serial_sequence('fabricante','id'), (SELECT max(id) FROM fabricante));

INSERT INTO producto (id, nombre, presentacion, contenido, precioventa, estado, categoria_id, fabricante_id) VALUES
(1, 'Paracetamol', 'Caja', NULL, 10, 'ACTIVO', 1, 1),
(2, 'Ibuprofeno', 'Caja', NULL, 20, 'ACTIVO', 1, 2),
(3, 'Loratadina', 'Caja', NULL, 30, 'ACTIVO', 2, 3),
(4, 'Cetirizina', 'Caja', NULL, 40, 'ACTIVO', 2, 4),
(5, 'Omeprazol', 'Caja', NULL, 50, 'ACTIVO', 3, 5),
(6, 'Famotidina', 'Caja', NULL, 60, 'ACTIVO', 3, 6),
(7, 'Clotrimazol', 'Caja', NULL, 70, 'ACTIVO', 4, 7),
(8, 'Hidrocortisona', 'Caja', NULL, 80, 'ACTIVO', 4, 8),
(9, 'Vitamina C', 'Caja', NULL, 90, 'ACTIVO', 5, 9),
(10, 'Vitamina D', 'Caja', NULL, 100, 'ACTIVO', 5, 10),
(11, 'Amoxicilina', 'Caja', NULL, 110, 'ACTIVO', 11, 11),
(12, 'Cefalexina', 'Caja', NULL, 120, 'ACTIVO', 11, 1),
(13, 'Gasas', 'Paquete', NULL, 130, 'ACTIVO', 6, 2),
(14, 'Vendas', 'Paquete', NULL, 140, 'ACTIVO', 6, 3),
(15, 'Jabón', 'Paquete', NULL, 150, 'ACTIVO', 7, 4),
(16, 'Gel limpiador', 'Paquete', NULL, 160, 'ACTIVO', 7, 5),
(17, 'Termómetro', 'Paquete', NULL, 170, 'ACTIVO', 8, 6),
(18, 'Pastillero', 'Paquete', NULL, 180, 'ACTIVO', 8, 7),
(19, 'Cubrebocas', 'Paquete', NULL, 190, 'ACTIVO', 9, 8),
(20, 'Guantes', 'Paquete', NULL, 200, 'ACTIVO', 9, 9),
(21, 'Crema', 'Paquete', NULL, 210, 'ACTIVO', 10, 10),
(22, 'Toallitas', 'Paquete', NULL, 220, 'ACTIVO', 10, 11),
(23, 'Algodón', 'Paquete', NULL, 230, 'ACTIVO', 6, 1),
(24, 'Cinta médica', 'Paquete', NULL, 240, 'ACTIVO', 6, 2);
SELECT setval(pg_get_serial_sequence('producto','id'), (SELECT max(id) FROM producto));

INSERT INTO medicamento (producto_id, principioactivo, concentracion, requierereceta) VALUES
(1, 'Paracetamol', NULL, false),
(2, 'Ibuprofeno', NULL, false),
(3, 'Loratadina', NULL, false),
(4, 'Cetirizina', NULL, false),
(5, 'Omeprazol', NULL, false),
(6, 'Famotidina', NULL, false),
(7, 'Clotrimazol', NULL, false),
(8, 'Hidrocortisona', NULL, false),
(9, 'Vitamina C', NULL, false),
(10, 'Vitamina D', NULL, false),
(11, 'Amoxicilina', NULL, true),
(12, 'Cefalexina', NULL, true);

INSERT INTO otro_producto (producto_id, tipoproducto, unidadventa) VALUES
(13, 'Artículo de farmacia', 'pieza'),
(14, 'Artículo de farmacia', 'pieza'),
(15, 'Artículo de farmacia', 'pieza'),
(16, 'Artículo de farmacia', 'pieza'),
(17, 'Artículo de farmacia', 'pieza'),
(18, 'Artículo de farmacia', 'pieza'),
(19, 'Artículo de farmacia', 'pieza'),
(20, 'Artículo de farmacia', 'pieza'),
(21, 'Artículo de farmacia', 'pieza'),
(22, 'Artículo de farmacia', 'pieza'),
(23, 'Artículo de farmacia', 'pieza'),
(24, 'Artículo de farmacia', 'pieza');

INSERT INTO compra (id, fecha, subtotal, descuento, impuesto, total, estado) VALUES
(1, '2026-10-01', 2960, 0, 0, 2960, 'RECIBIDA'),
(2, '2026-10-02', 1280, 0, 0, 1280, 'RECIBIDA'),
(3, '2026-10-03', 1440, 0, 0, 1440, 'RECIBIDA'),
(4, '2026-10-04', 1600, 0, 0, 1600, 'RECIBIDA'),
(5, '2026-10-05', 1760, 0, 0, 1760, 'RECIBIDA'),
(6, '2026-10-06', 1920, 0, 0, 1920, 'RECIBIDA'),
(7, '2026-10-07', 2080, 0, 0, 2080, 'RECIBIDA'),
(8, '2026-10-08', 2240, 0, 0, 2240, 'RECIBIDA'),
(9, '2026-10-09', 2400, 0, 0, 2400, 'RECIBIDA'),
(10, '2026-10-10', 2560, 0, 0, 2560, 'RECIBIDA'),
(11, '2026-10-11', 2720, 0, 0, 2720, 'RECIBIDA'),
(12, '2026-10-12', 2880, 0, 0, 2880, 'RECIBIDA');
SELECT setval(pg_get_serial_sequence('compra','id'), (SELECT max(id) FROM compra));

INSERT INTO detalle_compra (compra_id, producto_id, cantidad, preciounitario, descuento) VALUES
(1, 1, 10, 8, 0),
(1, 13, 10, 104, 0),
(1, 11, 10, 88, 0),
(1, 12, 10, 96, 0),
(2, 2, 10, 16, 0),
(2, 14, 10, 112, 0),
(3, 3, 10, 24, 0),
(3, 15, 10, 120, 0),
(4, 4, 10, 32, 0),
(4, 16, 10, 128, 0),
(5, 5, 10, 40, 0),
(5, 17, 10, 136, 0),
(6, 6, 10, 48, 0),
(6, 18, 10, 144, 0),
(7, 7, 10, 56, 0),
(7, 19, 10, 152, 0),
(8, 8, 10, 64, 0),
(8, 20, 10, 160, 0),
(9, 9, 10, 72, 0),
(9, 21, 10, 168, 0),
(10, 10, 10, 80, 0),
(10, 22, 10, 176, 0),
(11, 11, 10, 88, 0),
(11, 23, 10, 184, 0),
(12, 12, 10, 96, 0),
(12, 24, 10, 192, 0);

INSERT INTO lote (producto_id, numerolote, compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles, estado) VALUES
(1, 'L1-1', 1, '2026-10-01', '2028-10-01', 10, 9, 'DISPONIBLE'),
(13, 'L1-13', 1, '2026-10-01', '2028-10-01', 10, 10, 'DISPONIBLE'),
(11, 'L1-11', 1, '2026-10-01', '2028-10-01', 10, 10, 'DISPONIBLE'),
(12, 'L1-12', 1, '2026-10-01', '2028-10-01', 10, 10, 'DISPONIBLE'),
(2, 'L2-2', 2, '2026-10-02', '2028-10-01', 10, 9, 'DISPONIBLE'),
(14, 'L2-14', 2, '2026-10-02', '2028-10-01', 10, 10, 'DISPONIBLE'),
(3, 'L3-3', 3, '2026-10-03', '2028-10-01', 10, 9, 'DISPONIBLE'),
(15, 'L3-15', 3, '2026-10-03', '2028-10-01', 10, 10, 'DISPONIBLE'),
(4, 'L4-4', 4, '2026-10-04', '2028-10-01', 10, 9, 'DISPONIBLE'),
(16, 'L4-16', 4, '2026-10-04', '2028-10-01', 10, 10, 'DISPONIBLE'),
(5, 'L5-5', 5, '2026-10-05', '2028-10-01', 10, 9, 'DISPONIBLE'),
(17, 'L5-17', 5, '2026-10-05', '2028-10-01', 10, 10, 'DISPONIBLE'),
(6, 'L6-6', 6, '2026-10-06', '2028-10-01', 10, 9, 'DISPONIBLE'),
(18, 'L6-18', 6, '2026-10-06', '2028-10-01', 10, 10, 'DISPONIBLE'),
(7, 'L7-7', 7, '2026-10-07', '2028-10-01', 10, 9, 'DISPONIBLE'),
(19, 'L7-19', 7, '2026-10-07', '2028-10-01', 10, 10, 'DISPONIBLE'),
(8, 'L8-8', 8, '2026-10-08', '2028-10-01', 10, 9, 'DISPONIBLE'),
(20, 'L8-20', 8, '2026-10-08', '2028-10-01', 10, 10, 'DISPONIBLE'),
(9, 'L9-9', 9, '2026-10-09', '2028-10-01', 10, 9, 'DISPONIBLE'),
(21, 'L9-21', 9, '2026-10-09', '2028-10-01', 10, 10, 'DISPONIBLE'),
(10, 'L10-10', 10, '2026-10-10', '2028-10-01', 10, 9, 'DISPONIBLE'),
(22, 'L10-22', 10, '2026-10-10', '2028-10-01', 10, 10, 'DISPONIBLE'),
(11, 'L11-11', 11, '2026-10-11', '2028-10-01', 10, 9, 'DISPONIBLE'),
(23, 'L11-23', 11, '2026-10-11', '2028-10-01', 10, 10, 'DISPONIBLE'),
(12, 'L12-12', 12, '2026-10-12', '2028-10-01', 10, 9, 'DISPONIBLE'),
(24, 'L12-24', 12, '2026-10-12', '2028-10-01', 10, 10, 'DISPONIBLE');

INSERT INTO venta (id, fechahora, subtotal, descuento, impuesto, total, metodopago, estado) VALUES
(1, '2026-11-01 12:00:00', 9, 0, 0, 9, 'EFECTIVO', 'COMPLETADA'),
(2, '2026-11-02 12:00:00', 18, 0, 0, 18, 'TARJETA', 'COMPLETADA'),
(3, '2026-11-03 12:00:00', 27, 0, 0, 27, 'EFECTIVO', 'COMPLETADA'),
(4, '2026-11-04 12:00:00', 36, 0, 0, 36, 'TARJETA', 'COMPLETADA'),
(5, '2026-11-05 12:00:00', 45, 0, 0, 45, 'EFECTIVO', 'COMPLETADA'),
(6, '2026-11-06 12:00:00', 54, 0, 0, 54, 'TARJETA', 'COMPLETADA'),
(7, '2026-11-07 12:00:00', 63, 0, 0, 63, 'EFECTIVO', 'COMPLETADA'),
(8, '2026-11-08 12:00:00', 72, 0, 0, 72, 'TARJETA', 'COMPLETADA'),
(9, '2026-11-09 12:00:00', 81, 0, 0, 81, 'EFECTIVO', 'COMPLETADA'),
(10, '2026-11-10 12:00:00', 90, 0, 0, 90, 'TARJETA', 'COMPLETADA'),
(11, '2026-11-11 12:00:00', 99, 0, 0, 99, 'EFECTIVO', 'COMPLETADA'),
(12, '2026-11-12 12:00:00', 108, 0, 0, 108, 'TARJETA', 'COMPLETADA');
SELECT setval(pg_get_serial_sequence('venta','id'), (SELECT max(id) FROM venta));

INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario, descuento) VALUES
(1, 1, 1, 9, 0),
(2, 2, 1, 18, 0),
(3, 3, 1, 27, 0),
(4, 4, 1, 36, 0),
(5, 5, 1, 45, 0),
(6, 6, 1, 54, 0),
(7, 7, 1, 63, 0),
(8, 8, 1, 72, 0),
(9, 9, 1, 81, 0),
(10, 10, 1, 90, 0),
(11, 11, 1, 99, 0),
(12, 12, 1, 108, 0);
COMMIT;
