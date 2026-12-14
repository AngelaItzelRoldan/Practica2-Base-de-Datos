SELECT producto_id,count(*) AS lotes FROM lote WHERE disponibles>0 GROUP BY producto_id HAVING count(*)>1 ORDER BY producto_id;
