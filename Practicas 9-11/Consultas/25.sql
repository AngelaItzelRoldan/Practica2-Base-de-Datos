WITH stock AS (SELECT producto_id,sum(disponibles) AS unidades FROM lote GROUP BY producto_id) SELECT * FROM stock WHERE unidades>10 ORDER BY producto_id;
