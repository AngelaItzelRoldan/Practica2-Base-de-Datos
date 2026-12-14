SELECT categoria_id,count(*) AS n FROM producto WHERE estado='ACTIVO' GROUP BY categoria_id HAVING count(*)>=3 ORDER BY categoria_id;
