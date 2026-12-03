# David García Fernández · borrador individual

## 14. ¿Qué productos aparecen en el catálogo aunque no tengan lotes? Muestra cada lote si existe.

```text
π id, numerolote ((π id (producto)) ⟕ id = producto_id (π producto_id, numerolote (lote)))
```

```sql
SELECT p.id,l.numerolote FROM producto p LEFT JOIN lote l ON p.id=l.producto_id;
```

[Resultado SQL del contenedor](../evidencias/14-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/14-relax.png)

## 15. ¿Qué fabricantes surten productos de más de 150 pesos?

```text
π fabricante_id (σ precioventa > 150 (producto))
```

```sql
SELECT DISTINCT fabricante_id FROM producto WHERE precioventa>150;
```

[Resultado SQL del contenedor](../evidencias/15-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/15-relax.png)

## 16. ¿Cuántas unidades disponibles reúne cada producto con lotes?

```text
γ producto_id; sum(disponibles) → existencia (lote)
```

```sql
SELECT producto_id,sum(disponibles) AS existencia FROM lote GROUP BY producto_id;
```

[Resultado SQL del contenedor](../evidencias/16-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/16-relax.png)

## Descomposición

Si una categoría cambia de nombre, la ficha plana exige corregir todos sus productos. En clase se actualiza una sola fila. articulo conserva categoria_id y así cada producto recupera su categoría mediante una reunión.

Para la entrega individual: revisar las consultas, explicar la descomposición con palabras propias y firmar la versión revisada.
