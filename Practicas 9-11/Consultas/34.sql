SELECT c.id FROM compra c WHERE EXISTS (SELECT 1 FROM detalle_compra d WHERE d.compra_id=c.id AND d.producto_id=12) ORDER BY c.id;
