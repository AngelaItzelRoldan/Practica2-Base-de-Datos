SELECT metodopago,sum(total) AS pesos FROM venta WHERE estado='COMPLETADA' GROUP BY metodopago HAVING sum(total)>300 ORDER BY metodopago;
