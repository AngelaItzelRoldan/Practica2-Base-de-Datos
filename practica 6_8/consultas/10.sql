SELECT f.id AS fabricante_id,p.id AS producto_id FROM fabricante f LEFT JOIN producto p ON f.id=p.fabricante_id;
