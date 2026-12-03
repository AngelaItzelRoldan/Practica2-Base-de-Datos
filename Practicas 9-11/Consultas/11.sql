SELECT p.id,p.nombre,m.principioactivo FROM producto p JOIN medicamento m ON m.producto_id=p.id ORDER BY p.id;
