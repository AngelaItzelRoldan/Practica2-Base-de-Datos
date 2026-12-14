SELECT id,nombre FROM producto WHERE precioventa>(SELECT avg(precioventa) FROM producto) ORDER BY id;
