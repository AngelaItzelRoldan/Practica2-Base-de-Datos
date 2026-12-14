SELECT a.id AS primero,b.id AS segundo FROM producto a JOIN producto b ON a.categoria_id=b.categoria_id AND a.id<b.id ORDER BY a.id,b.id;
