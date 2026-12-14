SELECT metodopago,count(id) AS operaciones FROM venta WHERE estado='COMPLETADA' GROUP BY metodopago;
