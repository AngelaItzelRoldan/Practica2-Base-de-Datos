SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM lote l WHERE l.producto_id=p.id AND l.disponibles=9) ORDER BY p.id;
