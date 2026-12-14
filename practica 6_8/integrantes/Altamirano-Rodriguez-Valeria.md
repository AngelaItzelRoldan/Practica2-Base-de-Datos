# Valeria Altamirano Rodríguez · borrador individual

## 17. ¿Qué categorías hay, incluso si aún no tienen un producto registrado?

```text
π cat, articulo ((ρ cat ← id (π id (categoria))) ⟕ cat = categoria_id (ρ articulo ← id (π id, categoria_id (producto))))
```

```sql
SELECT c.id AS cat,p.id AS articulo FROM categoria c LEFT JOIN producto p ON p.categoria_id=c.id;
```

[Resultado SQL del contenedor](../evidencias/17-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/17-relax.png)

## 18. ¿Cuál es el mayor precio vigente de un producto activo por fabricante?

```text
γ fabricante_id; max(precioventa) → maximo (σ estado = 'ACTIVO' (producto))
```

```sql
SELECT fabricante_id,max(precioventa) AS maximo FROM producto WHERE estado='ACTIVO' GROUP BY fabricante_id;
```

[Resultado SQL del contenedor](../evidencias/18-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/18-relax.png)

## 19. ¿Qué compras recibieron artículos de higiene, curación u otros productos del subtipo otro_producto?

```text
π compra_id (detalle_compra ⨝ (π producto_id (otro_producto)))
```

```sql
SELECT DISTINCT d.compra_id FROM detalle_compra d JOIN otro_producto o ON o.producto_id=d.producto_id;
```

[Resultado SQL del contenedor](../evidencias/19-sql.csv) · ![Árbol y resultado de RelaX](../evidencias/19-relax.png)

## Descomposición

La descomposición separa dos hechos: el producto pertenece a una categoría y el identificador de categoría tiene un nombre. Como categoria_id es clave en clase, reunir ambas tablas no multiplica un producto.

Para la entrega individual: revisar las consultas, explicar la descomposición con palabras propias y firmar la versión revisada.
