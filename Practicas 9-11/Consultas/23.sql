SELECT c.id,c.nombre FROM categoria c WHERE NOT EXISTS (SELECT 1 FROM producto p WHERE p.categoria_id=c.id) ORDER BY c.id;
