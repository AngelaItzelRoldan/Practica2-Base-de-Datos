SELECT v.id,v.fechahora,p.nombre,d.cantidad FROM venta v JOIN detalle_venta d ON d.venta_id=v.id JOIN producto p ON p.id=d.producto_id ORDER BY v.id,p.id;
