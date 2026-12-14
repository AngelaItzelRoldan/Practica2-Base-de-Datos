# Garcia Fernandez David · borrador individual

Vista previa de hasta cinco filas por resultado. CSV completo enlazado. Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

## 28. ¿Qué productos se venden por debajo del precio de catálogo?

~~~text
{ p.id | producto(p) and exists d (detalle_venta(d) and d.producto_id = p.id and d.preciounitario < p.precioventa) }
~~~

~~~sql
SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM detalle_venta d WHERE d.producto_id=p.id AND d.preciounitario<p.precioventa) ORDER BY p.id;
~~~

**0 filas** · [CSV](../evidencias/28.csv)

| id |
| --- |

## 29. ¿Qué compras superaron mil pesos?

~~~text
π id (σ total > 1000 (compra))
~~~

~~~sql
SELECT id FROM compra WHERE total>1000 ORDER BY id;
~~~

**300 filas** · [CSV](../evidencias/29.csv)

| id |
| --- |
| 1 |
| 2 |
| 3 |
| 4 |
| 5 |

## 30. ¿Qué lotes conservan exactamente nueve unidades?

~~~text
π producto_id, numerolote (σ disponibles = 9 (lote))
~~~

~~~sql
SELECT producto_id,numerolote FROM lote WHERE disponibles=9 ORDER BY producto_id,numerolote;
~~~

**4 filas** · [CSV](../evidencias/30.csv)

| producto_id | numerolote |
| --- | --- |
| 7 | L2607-7-8892 |
| 29 | L2610-29-6621 |
| 347 | L2606-347-2065 |
| 471 | L2605-471-3596 |

Firma tras revisión personal __________________
