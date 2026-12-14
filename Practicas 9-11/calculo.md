# 1.1 · Cálculo de tuplas

Vista previa de hasta cinco filas por resultado. CSV completo enlazado. Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

El grupo usa proyecciones de los CSV del equipo. Para T5 se redujo detalle_compra antes de cargarlo en RelaX porque el producto cartesiano completo agotó la memoria. El medicamento 4 requiere receta y solo aparece en la compra 40. Toda respuesta válida debe incluirlo. Se conservan las seis líneas de esa compra y el catálogo completo de medicamentos. Así se mantiene exactamente el resultado. SQL evalúa las 300 compras sin reducción. Esta equivalencia depende de estos datos.

~~~sql
SELECT * FROM detalle_compra WHERE compra_id IN
(SELECT compra_id FROM detalle_compra WHERE producto_id=4);
~~~
 Cada variable libre procede de una relación finita. Las demás están ligadas por EXISTS. T2 exige un testigo, T3 excluye su existencia y T5 descarta contraejemplos. El orden de presentación no afecta la igualdad de conjuntos.

## T1. ¿Qué artículos cuestan 180 pesos o más?

~~~text
{ p.id | producto(p) and p.precioventa >= 180 }
~~~

~~~sql
SELECT id FROM producto WHERE precioventa>=180 ORDER BY id;
~~~

**264 filas** · [CSV](evidencias/T1.csv)

| id |
| --- |
| 1 |
| 6 |
| 7 |
| 9 |
| 10 |

![Captura pendiente TRC T1](evidencias/T1.png)

## T2. ¿Qué productos tienen un lote con nueve unidades?

~~~text
{ p.id | producto(p) and exists l (lote(l) and l.producto_id = p.id and l.disponibles = 9) }
~~~

~~~sql
SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM lote l WHERE l.producto_id=p.id AND l.disponibles=9) ORDER BY p.id;
~~~

**4 filas** · [CSV](evidencias/T2.csv)

| id |
| --- |
| 7 |
| 29 |
| 347 |
| 471 |

![Captura pendiente TRC T2](evidencias/T2.png)

## T3. ¿Qué fabricantes no tienen productos?

~~~text
{ f.id | fabricante(f) and not exists p (producto(p) and p.fabricante_id = f.id) }
~~~

~~~sql
SELECT f.id FROM fabricante f WHERE NOT EXISTS (SELECT 1 FROM producto p WHERE p.fabricante_id=f.id) ORDER BY f.id;
~~~

**0 filas** · [CSV](evidencias/T3.csv)

| id |
| --- |

![Captura pendiente TRC T3](evidencias/T3.png)

## T4. ¿Qué ventas se pagaron con tarjeta?

~~~text
{ v.id | venta(v) and v.metodopago = 'TARJETA' }
~~~

~~~sql
SELECT id FROM venta WHERE metodopago='TARJETA' ORDER BY id;
~~~

**385 filas** · [CSV](evidencias/T4.csv)

| id |
| --- |
| 4 |
| 7 |
| 12 |
| 15 |
| 21 |

![Captura pendiente TRC T4](evidencias/T4.png)

## T5. ¿Qué compras con detalle incluyen todos los productos con receta?

~~~text
{ d.compra_id | detalle_compra(d) and not exists m (medicamento(m) and m.requierereceta = true and not exists x (detalle_compra(x) and x.compra_id = d.compra_id and x.producto_id = m.producto_id)) }
~~~

~~~sql
SELECT DISTINCT d.compra_id FROM detalle_compra d WHERE NOT EXISTS (SELECT 1 FROM medicamento m WHERE m.requierereceta AND NOT EXISTS (SELECT 1 FROM detalle_compra x WHERE x.compra_id=d.compra_id AND x.producto_id=m.producto_id)) ORDER BY d.compra_id;
~~~

**0 filas** · [CSV](evidencias/T5.csv)

| compra_id |
| --- |

![Captura pendiente TRC T5](evidencias/T5.png)


## 1.2 · Cálculo de dominios para T1

~~~text
{ i | ∃v ∃f (producto(i,v,f) ∧ v ≥ 180) }
~~~

En la proyección de RelaX, i es el identificador libre, v el precio y f el fabricante. Los dos últimos están cuantificados. En tuplas p representa el registro completo. Prefiero p.precioventa porque identifica el atributo sin memorizar su posición.

## 1.3 · División de la consulta 13 de la práctica anterior

~~~text
π compra_id, producto_id (detalle_compra) ÷ π producto_id (σ requierereceta = true (medicamento))
~~~

T5 muestra TRC y SQL. El álgebra indica cómo proyectar y dividir. El cálculo declara qué compras cumplen ∀m con receta, ∃x de esa compra con el producto m. SQL implementa esa condición buscando si hay algún medicamento requerido sin línea correspondiente. Si el divisor estuviera vacío, pasarían todas las compras con detalle.

Con estos datos se requieren 221 productos distintos y una compra tiene a lo sumo 6 líneas. Por tanto los tres lenguajes dan el conjunto vacío. La versión anterior de ejemplo devolvía la compra 1 con dos medicamentos requeridos. Cambió la población. Para reproducir la equivalencia hay que ejecutar la división sobre el grupo incluido.

La ejecución local del motor de RelaX coincidió con SQLite en los cinco conjuntos de identificadores, incluidos los dos vacíos.
