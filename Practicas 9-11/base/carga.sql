BEGIN;
\copy categoria (id,nombre,descripcion,estado) FROM 'datos/limpio/categoria.csv' WITH (FORMAT csv, HEADER true)
SELECT setval(pg_get_serial_sequence('categoria','id'),max(id)) FROM categoria;
\copy fabricante (id,nombre,correo,sitioweb,telefono,pais,estado,codigopostal) FROM 'datos/limpio/fabricante.csv' WITH (FORMAT csv, HEADER true)
SELECT setval(pg_get_serial_sequence('fabricante','id'),max(id)) FROM fabricante;
\copy producto (id,nombre,presentacion,contenido,precioventa,estado,categoria_id,fabricante_id) FROM 'datos/limpio/producto.csv' WITH (FORMAT csv, HEADER true)
SELECT setval(pg_get_serial_sequence('producto','id'),max(id)) FROM producto;
\copy medicamento (producto_id,principioactivo,concentracion,requierereceta) FROM 'datos/limpio/medicamento.csv' WITH (FORMAT csv, HEADER true)
\copy otro_producto (producto_id,tipoproducto,unidadventa) FROM 'datos/limpio/otro_producto.csv' WITH (FORMAT csv, HEADER true)
\copy compra (id,fecha,subtotal,descuento,impuesto,total,estado) FROM 'datos/limpio/compra.csv' WITH (FORMAT csv, HEADER true)
SELECT setval(pg_get_serial_sequence('compra','id'),max(id)) FROM compra;
\copy detalle_compra (compra_id,producto_id,cantidad,preciounitario,descuento) FROM 'datos/limpio/detalle_compra.csv' WITH (FORMAT csv, HEADER true)
\copy lote (producto_id,numerolote,compra_id,fechafabricacion,fechacaducidad,cantidadrecibida,disponibles,estado) FROM 'datos/limpio/lote.csv' WITH (FORMAT csv, HEADER true)
\copy venta (id,fechahora,subtotal,descuento,impuesto,total,metodopago,estado) FROM 'datos/limpio/venta.csv' WITH (FORMAT csv, HEADER true)
SELECT setval(pg_get_serial_sequence('venta','id'),max(id)) FROM venta;
\copy detalle_venta (venta_id,producto_id,cantidad,preciounitario,descuento) FROM 'datos/limpio/detalle_venta.csv' WITH (FORMAT csv, HEADER true)
COMMIT;
