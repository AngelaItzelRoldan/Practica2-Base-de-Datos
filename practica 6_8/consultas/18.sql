SELECT fabricante_id,max(precioventa) AS maximo FROM producto WHERE estado='ACTIVO' GROUP BY fabricante_id;
