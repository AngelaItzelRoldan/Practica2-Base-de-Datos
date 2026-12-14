# Angela Itzel Roldán Rumbo · borrador individual

## 20. ¿Qué ventas incluyen todos los artículos de la primera compra (compra 1)?

```text
(π venta_id, producto_id (detalle_venta)) ÷ (π producto_id (σ compra_id = 1 (detalle_compra)))
```

```sql
SELECT DISTINCT d.venta_id FROM detalle_venta d WHERE NOT EXISTS (SELECT 1 FROM detalle_compra c WHERE c.compra_id=1 AND NOT EXISTS (SELECT 1 FROM detalle_venta x WHERE x.venta_id=d.venta_id AND x.producto_id=c.producto_id));
```

[Resultado SQL del contenedor](../evidencias/20-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/20-relax.png)

## 21. ¿Qué productos se compraron a menos de 50 pesos por unidad?

```text
π producto_id (σ preciounitario < 50 (detalle_compra))
```

```sql
SELECT DISTINCT producto_id FROM detalle_compra WHERE preciounitario<50;
```

[Resultado SQL del contenedor](../evidencias/21-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/21-relax.png)

## 22. ¿Cuántas ventas completadas hay por método de pago?

```text
γ metodopago; count(id) → operaciones (σ estado = 'COMPLETADA' (venta))
```

```sql
SELECT metodopago,count(id) AS operaciones FROM venta WHERE estado='COMPLETADA' GROUP BY metodopago;
```

[Resultado SQL del contenedor](../evidencias/22-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/22-relax.png)

## Descomposición

Para demostrar que se conservaron los datos, la migración resta con EXCEPT ALL las filas reconstruidas de las originales y luego invierte la resta. Si ambas diferencias están vacías, se conservaron también las multiplicidades.

Para la entrega individual: revisar las consultas, explicar la descomposición con palabras propias y firmar la versión revisada.
