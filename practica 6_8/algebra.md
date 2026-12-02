# Álgebra relacional de Farmacontrol

## 01. ¿Qué productos cuestan al menos 100 pesos?

```text
σ precioventa ≥ 100 (producto)
```

```sql
SELECT * FROM producto WHERE precioventa >= 100;
```

[Resultado SQL del contenedor](evidencias/01-sql.csv) · ![Árbol y resultado de RelaX](evidencias/01-relax.png)

La selección conserva todas las columnas.

## 02. ¿Qué presentaciones distintas se comercializan?

```text
π presentacion (producto)
```

```sql
SELECT DISTINCT presentacion FROM producto;
```

[Resultado SQL del contenedor](evidencias/02-sql.csv) · ![Árbol y resultado de RelaX](evidencias/02-relax.png)

La proyección elimina presentaciones repetidas.

## 03. ¿Qué productos activos cuestan menos de 100 pesos?

```text
π id, nombre (σ estado = 'ACTIVO' ∧ precioventa < 100 (producto))
```

```sql
SELECT id,nombre FROM producto WHERE estado='ACTIVO' AND precioventa<100;
```

[Resultado SQL del contenedor](evidencias/03-sql.csv) · ![Árbol y resultado de RelaX](evidencias/03-relax.png)

Primero se filtran las filas y luego se eligen id y nombre.

## 04. ¿Qué productos aparecen en compras o ventas?

```text
(π producto_id (detalle_compra)) ∪ (π producto_id (detalle_venta))
```

```sql
SELECT producto_id FROM detalle_compra UNION SELECT producto_id FROM detalle_venta;
```

[Resultado SQL del contenedor](evidencias/04-sql.csv) · ![Árbol y resultado de RelaX](evidencias/04-relax.png)

Unión compatible: ambas proyecciones tienen sólo producto_id entero.

## 05. ¿Qué productos se compraron y no se vendieron?

```text
(π producto_id (detalle_compra)) - (π producto_id (detalle_venta))
```

```sql
SELECT producto_id FROM detalle_compra EXCEPT SELECT producto_id FROM detalle_venta;
```

[Resultado SQL del contenedor](evidencias/05-sql.csv) · ![Árbol y resultado de RelaX](evidencias/05-relax.png)

La diferencia es dirigida: comprados menos vendidos.

## 06. ¿Qué productos aparecen tanto en compras como en ventas?

```text
(π producto_id (detalle_compra)) ∩ (π producto_id (detalle_venta))
```

```sql
SELECT producto_id FROM detalle_compra INTERSECT SELECT producto_id FROM detalle_venta;
```

[Resultado SQL del contenedor](evidencias/06-sql.csv) · ![Árbol y resultado de RelaX](evidencias/06-relax.png)

La intersección exige que el artículo esté en ambos movimientos.

## 07. ¿Cuáles son todas las parejas posibles de categoría y fabricante?

```text
(ρ cat ← id (π id (categoria))) ⨯ (ρ fab ← id (π id (fabricante)))
```

```sql
SELECT c.id AS cat,f.id AS fab FROM categoria c CROSS JOIN fabricante f;
```

[Resultado SQL del contenedor](evidencias/07-sql.csv) · ![Árbol y resultado de RelaX](evidencias/07-relax.png)

El producto cartesiano produce 12 × 12 = 144 parejas posibles, incluidas combinaciones que ningún producto usa.

## 08. ¿Qué principios activos corresponden a los productos registrados?

```text
(ρ producto_id ← id (π id, nombre (producto))) ⨝ (π producto_id, principioactivo (medicamento))
```

```sql
SELECT p.id AS producto_id,p.nombre,m.principioactivo FROM producto p JOIN medicamento m ON p.id=m.producto_id;
```

[Resultado SQL del contenedor](evidencias/08-sql.csv) · ![Árbol y resultado de RelaX](evidencias/08-relax.png)

Se conserva únicamente el producto que aparece en medicamento. La clave común es producto_id.

## 09. ¿Qué productos tienen un precio de catálogo mayor que el precio registrado en alguna venta del mismo producto?

```text
π producto.id (producto ⨝ producto.id = detalle_venta.producto_id ∧ producto.precioventa > detalle_venta.preciounitario detalle_venta)
```

```sql
SELECT DISTINCT p.id FROM producto p JOIN detalle_venta d ON p.id=d.producto_id AND p.precioventa>d.preciounitario;
```

[Resultado SQL del contenedor](evidencias/09-sql.csv) · ![Árbol y resultado de RelaX](evidencias/09-relax.png)

La condición theta combina igualdad de identificadores y desigualdad de precios.

## 10. ¿Qué fabricantes tienen productos y cuáles aún no tienen ninguno?

```text
π fabricante_id, producto_id ((ρ fabricante_id ← id (π id (fabricante))) ⟕ (ρ producto_id ← id (π id, fabricante_id (producto))))
```

```sql
SELECT f.id AS fabricante_id,p.id AS producto_id FROM fabricante f LEFT JOIN producto p ON f.id=p.fabricante_id;
```

[Resultado SQL del contenedor](evidencias/10-sql.csv) · ![Árbol y resultado de RelaX](evidencias/10-relax.png)

El fabricante sin artículos conserva su fila con producto_id nulo.

## 11. ¿Cuántos productos hay por categoría?

```text
γ categoria_id; count(id) → productos (producto)
```

```sql
SELECT categoria_id,count(id) AS productos FROM producto GROUP BY categoria_id;
```

[Resultado SQL del contenedor](evidencias/11-sql.csv) · ![Árbol y resultado de RelaX](evidencias/11-relax.png)

Cada categoría representada produce un solo conteo.

## 12. ¿Cuántas unidades se vendieron de cada producto con movimientos?

```text
γ producto_id; sum(cantidad) → unidades (detalle_venta)
```

```sql
SELECT producto_id,sum(cantidad) AS unidades FROM detalle_venta GROUP BY producto_id;
```

[Resultado SQL del contenedor](evidencias/12-sql.csv) · ![Árbol y resultado de RelaX](evidencias/12-relax.png)

Se suman unidades y no renglones.

## 13. ¿Qué compras incluyeron todos los productos que requieren receta?

```text
(π compra_id, producto_id (detalle_compra)) ÷ (π producto_id (σ requierereceta = true (medicamento)))
```

```sql
SELECT DISTINCT d.compra_id FROM detalle_compra d WHERE NOT EXISTS (SELECT 1 FROM medicamento m WHERE m.requierereceta AND NOT EXISTS (SELECT 1 FROM detalle_compra x WHERE x.compra_id=d.compra_id AND x.producto_id=m.producto_id));
```

[Resultado SQL del contenedor](evidencias/13-sql.csv) · ![Árbol y resultado de RelaX](evidencias/13-relax.png)

La compra debe contener cada medicamento del divisor. Un divisor vacío devuelve todos los identificadores presentes en el dividendo.

Las consultas y árboles de agua (2.3) están en [el análisis del almacén](almacen-y-formas-normales.md). Ver [cotejo fila por fila](evidencias/cotejo.md).
