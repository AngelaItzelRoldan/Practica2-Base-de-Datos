SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM detalle_venta d WHERE d.producto_id=p.id AND d.preciounitario<p.precioventa) ORDER BY p.id;
