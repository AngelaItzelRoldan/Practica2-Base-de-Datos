SELECT f.id,count(p.id) AS n FROM fabricante f LEFT JOIN producto p ON p.fabricante_id=f.id GROUP BY f.id ORDER BY f.id;
