SELECT producto_id,sum(cantidad) AS unidades FROM detalle_venta GROUP BY producto_id;
