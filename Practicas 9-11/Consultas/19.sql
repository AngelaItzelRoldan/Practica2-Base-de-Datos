SELECT id FROM producto WHERE precioventa>ALL (SELECT precioventa FROM producto WHERE categoria_id=1) ORDER BY id;
