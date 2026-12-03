SELECT id,total,sum(total) OVER (ORDER BY fechahora,id ROWS UNBOUNDED PRECEDING) AS acumulado FROM venta WHERE estado='COMPLETADA' ORDER BY fechahora,id;
