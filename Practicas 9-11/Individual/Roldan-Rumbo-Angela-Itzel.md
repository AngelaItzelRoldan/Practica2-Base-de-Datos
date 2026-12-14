# Roldan Rumbo Angela Itzel · borrador individual

Vista previa de hasta cinco filas por resultado. CSV completo enlazado. Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

## 34. ¿Qué compras contienen el artículo 12?

~~~text
{ c.id | compra(c) and exists d (detalle_compra(d) and d.compra_id = c.id and d.producto_id = 12) }
~~~

~~~sql
SELECT c.id FROM compra c WHERE EXISTS (SELECT 1 FROM detalle_compra d WHERE d.compra_id=c.id AND d.producto_id=12) ORDER BY c.id;
~~~

**7 filas** · [CSV](../evidencias/34.csv)

| id |
| --- |
| 8 |
| 84 |
| 155 |
| 164 |
| 192 |

## 35. ¿Qué ventas superan 70 pesos?

~~~text
π id, total (σ total > 70 (venta))
~~~

~~~sql
SELECT id,total FROM venta WHERE total>70 ORDER BY id;
~~~

**868 filas** · [CSV](../evidencias/35.csv)

| id | total |
| --- | --- |
| 1 | 395.9 |
| 2 | 195 |
| 3 | 246.6 |
| 4 | 1613.87 |
| 6 | 193.02 |

## 36. ¿Qué productos pertenecen a la categoría 6?

~~~text
π id, nombre (σ categoria_id = 6 (producto))
~~~

~~~sql
SELECT id,nombre FROM producto WHERE categoria_id=6 ORDER BY id;
~~~

**2 filas** · [CSV](../evidencias/36.csv)

| id | nombre |
| --- | --- |
| 85 | Avamys 2a |
| 291 | Loratadina |

Firma tras revisión personal __________________
