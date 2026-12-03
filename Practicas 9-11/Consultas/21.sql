SELECT n,count(*) AS categorias FROM (SELECT categoria_id,count(*) AS n FROM producto GROUP BY categoria_id) s GROUP BY n ORDER BY n;
