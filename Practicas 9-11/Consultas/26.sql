SELECT categoria_id,id,precioventa,dense_rank() OVER (PARTITION BY categoria_id ORDER BY precioventa DESC) AS posicion FROM producto ORDER BY categoria_id,posicion,id;
