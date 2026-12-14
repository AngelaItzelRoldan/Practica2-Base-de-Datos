SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM detalle_compra d WHERE d.producto_id=p.id AND d.cantidad>1) ORDER BY p.id;
