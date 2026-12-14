SELECT p.id AS producto_id,p.nombre,m.principioactivo FROM producto p JOIN medicamento m ON p.id=m.producto_id;
