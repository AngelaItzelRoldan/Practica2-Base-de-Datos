SELECT c.id AS cat,p.id AS articulo FROM categoria c LEFT JOIN producto p ON p.categoria_id=c.id;
