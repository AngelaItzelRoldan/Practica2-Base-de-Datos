SELECT DISTINCT p.id FROM producto p JOIN detalle_venta d ON p.id=d.producto_id AND p.precioventa>d.preciounitario;
