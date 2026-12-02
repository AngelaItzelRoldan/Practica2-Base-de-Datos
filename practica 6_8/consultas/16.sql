SELECT producto_id,sum(disponibles) AS existencia FROM lote GROUP BY producto_id;
