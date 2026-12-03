SELECT f.id FROM fabricante f WHERE EXISTS (SELECT 1 FROM producto p WHERE p.fabricante_id=f.id AND p.precioventa>=200) ORDER BY f.id;
