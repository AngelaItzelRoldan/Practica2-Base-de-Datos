SELECT round(avg(stock),2) AS media FROM (SELECT producto_id,sum(disponibles) AS stock FROM lote GROUP BY producto_id) s;
