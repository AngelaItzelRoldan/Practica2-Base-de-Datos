SELECT producto_id FROM detalle_compra EXCEPT SELECT producto_id FROM detalle_venta ORDER BY producto_id;
