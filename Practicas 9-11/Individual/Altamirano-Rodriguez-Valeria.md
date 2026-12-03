# Altamirano Rodriguez Valeria · borrador individual

Vista previa de hasta cinco filas por resultado. CSV completo enlazado. Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

## 31. ¿Qué fabricantes suministran al menos un producto de 200 pesos o más?

~~~text
{ f.id | fabricante(f) and exists p (producto(p) and p.fabricante_id = f.id and p.precioventa >= 200) }
~~~

~~~sql
SELECT f.id FROM fabricante f WHERE EXISTS (SELECT 1 FROM producto p WHERE p.fabricante_id=f.id AND p.precioventa>=200) ORDER BY f.id;
~~~

**43 filas** · [CSV](../evidencias/31.csv)

| id |
| --- |
| 2 |
| 3 |
| 4 |
| 5 |
| 6 |

## 32. ¿Qué ventas se pagaron en efectivo?

~~~text
π id (σ metodopago = 'EFECTIVO' (venta))
~~~

~~~sql
SELECT id FROM venta WHERE metodopago='EFECTIVO' ORDER BY id;
~~~

**518 filas** · [CSV](../evidencias/32.csv)

| id |
| --- |
| 2 |
| 3 |
| 5 |
| 6 |
| 8 |

## 33. ¿Qué productos cuestan menos de 25 pesos?

~~~text
π id, nombre (σ precioventa < 25 (producto))
~~~

~~~sql
SELECT id,nombre FROM producto WHERE precioventa<25 ORDER BY id;
~~~

**16 filas** · [CSV](../evidencias/33.csv)

| id | nombre |
| --- | --- |
| 5 | Acido Fólico |
| 13 | Agua Oxigenada |
| 14 | Agua Oxigenada |
| 15 | Agua Oxigenada |
| 16 | Agua Oxigenada |

Firma tras revisión personal __________________
