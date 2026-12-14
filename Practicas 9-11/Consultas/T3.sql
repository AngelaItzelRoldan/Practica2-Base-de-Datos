SELECT f.id FROM fabricante f WHERE NOT EXISTS (SELECT 1 FROM producto p WHERE p.fabricante_id=f.id) ORDER BY f.id;
