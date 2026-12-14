SELECT p.id,l.numerolote FROM producto p LEFT JOIN lote l ON p.id=l.producto_id;
