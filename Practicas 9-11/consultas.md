# 3.1 · Farmacontrol

Vista previa de hasta cinco filas por resultado. CSV completo enlazado. Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

### Proyección y orden

## 01. ¿Qué presentaciones se manejan por categoría?

~~~sql
SELECT DISTINCT categoria_id,presentacion FROM producto ORDER BY categoria_id,presentacion;
~~~

**457 filas** · [CSV](evidencias/01.csv)

| categoria_id | presentacion |
| --- | --- |
| 1 | Caja con 10 Cápsulas de 10 Mg. |
| 1 | Caja con 10 Cápsulas de 400 Mg. |
| 1 | Caja con 10 Cápsulas de 50 Mg. |
| 1 | Caja con 10 Tabletas 500 Mg. |
| 1 | Caja con 10 Tabletas de 10 Mg. |

Comprobación: Cada pareja categoría y presentación aparece una sola vez.

## 02. ¿Qué estados y métodos de pago se registraron?

~~~sql
SELECT DISTINCT estado,metodopago FROM venta ORDER BY estado,metodopago;
~~~

**6 filas** · [CSV](evidencias/02.csv)

| estado | metodopago |
| --- | --- |
| ANULADA | EFECTIVO |
| ANULADA | TARJETA |
| ANULADA | TRANSFERENCIA |
| COMPLETADA | EFECTIVO |
| COMPLETADA | TARJETA |

Comprobación: La combinación de estado y método se cuenta una vez aunque se repita en tickets.

### Condiciones

## 03. ¿Qué artículos empiezan por C?

~~~sql
SELECT id,nombre FROM producto WHERE nombre LIKE 'C%' ORDER BY id;
~~~

**55 filas** · [CSV](evidencias/03.csv)

| id | nombre |
| --- | --- |
| 110 | Cafiaspirina |
| 111 | Cafiaspirina |
| 112 | Cafiaspirina |
| 113 | Calcitriol |
| 114 | Canesten V |

Comprobación: Se contrasta la inicial del nombre con C.

## 04. ¿Cuáles cuestan entre 40 y 80 pesos?

~~~sql
SELECT id,precioventa FROM producto WHERE precioventa BETWEEN 40 AND 80 ORDER BY id;
~~~

**102 filas** · [CSV](evidencias/04.csv)

| id | precioventa |
| --- | --- |
| 3 | 54 |
| 20 | 75.5 |
| 22 | 69.5 |
| 23 | 49 |
| 24 | 51 |

Comprobación: Los dos extremos del intervalo están incluidos.

## 05. ¿Qué artículos de las categorías 1 y 2 carecen de contenido declarado?

~~~sql
SELECT id,nombre FROM producto WHERE categoria_id IN (1,2) AND contenido IS NULL ORDER BY id;
~~~

**21 filas** · [CSV](evidencias/05.csv)

| id | nombre |
| --- | --- |
| 53 | Amlodipino |
| 54 | Amlodipino |
| 115 | Captopril |
| 148 | Clopidogrel |
| 149 | Clopidogrel |

Comprobación: Deben cumplirse simultáneamente el filtro de categoría y la ausencia de contenido.

### Agregados

## 06. ¿Cuántos productos tienen contenido registrado y cuál es el precio promedio?

~~~sql
SELECT count(*) AS total,count(contenido) AS informados,round(avg(precioventa),2) AS media FROM producto;
~~~

**1 filas** · [CSV](evidencias/06.csv)

| total | informados | media |
| --- | --- | --- |
| 490 | 200 | 547.46 |

Comprobación: COUNT(*) considera las 490 filas. COUNT(contenido) ignora NULL, igual que AVG en su argumento.

## 07. ¿Cuál es la suma, mínimo y máximo de unidades disponibles por lote en el inventario global?

~~~sql
SELECT sum(disponibles) AS suma,min(disponibles) AS minimo,max(disponibles) AS maximo FROM lote;
~~~

**1 filas** · [CSV](evidencias/07.csv)

| suma | minimo | maximo |
| --- | --- | --- |
| 54849 | 0 | 200 |

Comprobación: Los tres agregados omiten valores nulos. El mínimo no supera el máximo.

### Agrupación

## 08. ¿Qué categorías tienen al menos tres artículos activos?

~~~sql
SELECT categoria_id,count(*) AS n FROM producto WHERE estado='ACTIVO' GROUP BY categoria_id HAVING count(*)>=3 ORDER BY categoria_id;
~~~

**15 filas** · [CSV](evidencias/08.csv)

| categoria_id | n |
| --- | --- |
| 1 | 32 |
| 2 | 19 |
| 3 | 6 |
| 4 | 19 |
| 5 | 41 |

Comprobación: WHERE descarta inactivos antes de agrupar. HAVING exige tres o más por grupo.

## 09. ¿Qué métodos acumulan más de 300 pesos en ventas completadas?

~~~sql
SELECT metodopago,sum(total) AS pesos FROM venta WHERE estado='COMPLETADA' GROUP BY metodopago HAVING sum(total)>300 ORDER BY metodopago;
~~~

**3 filas** · [CSV](evidencias/09.csv)

| metodopago | pesos |
| --- | --- |
| EFECTIVO | 376386.01 |
| TARJETA | 303000.29 |
| TRANSFERENCIA | 59139.06 |

Comprobación: Se excluyen ventas sin completar antes de sumar y se filtran sumas mayores de 300.

## 10. ¿Qué productos tienen varios lotes disponibles?

~~~sql
SELECT producto_id,count(*) AS lotes FROM lote WHERE disponibles>0 GROUP BY producto_id HAVING count(*)>1 ORDER BY producto_id;
~~~

**207 filas** · [CSV](evidencias/10.csv)

| producto_id | lotes |
| --- | --- |
| 2 | 2 |
| 5 | 7 |
| 6 | 2 |
| 7 | 3 |
| 9 | 2 |

Comprobación: Solo cuentan lotes con saldo positivo y se descartan grupos de un lote.

### Reuniones

## 11. ¿Qué artículos son medicamentos y cuál es su principio activo?

~~~sql
SELECT p.id,p.nombre,m.principioactivo FROM producto p JOIN medicamento m ON m.producto_id=p.id ORDER BY p.id;
~~~

**445 filas** · [CSV](evidencias/11.csv)

| id | nombre | principioactivo |
| --- | --- | --- |
| 1 | A.s.cor | NORFENILEFRINA, Clorhidrato de |
| 2 | Acarbosa | Acarbosa |
| 3 | Aciclovir | ACICLOVIR |
| 4 | Aciclovir | ACICLOVIR |
| 5 | Acido Fólico | ÁCIDO FÓLICO |

Comprobación: La clave del subtipo da exactamente una fila por cada uno de los 445 medicamentos.

## 12. ¿Cuántos artículos registra cada fabricante, incluidos los que tienen cero?

~~~sql
SELECT f.id,count(p.id) AS n FROM fabricante f LEFT JOIN producto p ON p.fabricante_id=f.id GROUP BY f.id ORDER BY f.id;
~~~

**61 filas** · [CSV](evidencias/12.csv)

| id | n |
| --- | --- |
| 1 | 2 |
| 2 | 1 |
| 3 | 1 |
| 4 | 4 |
| 5 | 1 |

Comprobación: LEFT JOIN conserva los 61 fabricantes. COUNT(p.id) vale cero sin coincidencias.

## 13. ¿Qué pares de artículos comparten categoría?

~~~sql
SELECT a.id AS primero,b.id AS segundo FROM producto a JOIN producto b ON a.categoria_id=b.categoria_id AND a.id<b.id ORDER BY a.id,b.id;
~~~

**35813 filas** · [CSV](evidencias/13.csv)

| primero | segundo |
| --- | --- |
| 1 | 5 |
| 1 | 6 |
| 1 | 7 |
| 1 | 8 |
| 1 | 9 |

Comprobación: Para n productos por categoría se obtienen n(n−1)/2 parejas sin invertirlas.

## 14. ¿Qué productos vendió caja y en qué fecha?

~~~sql
SELECT v.id,v.fechahora,p.nombre,d.cantidad FROM venta v JOIN detalle_venta d ON d.venta_id=v.id JOIN producto p ON p.id=d.producto_id ORDER BY v.id,p.id;
~~~

**2311 filas** · [CSV](evidencias/14.csv)

| id | fechahora | nombre | cantidad |
| --- | --- | --- | --- |
| 1 | 2026-10-25 11:10:00 | Atorvastatina | 1 |
| 1 | 2026-10-25 11:10:00 | Atorvastatina | 1 |
| 1 | 2026-10-25 11:10:00 | Gabapentina | 2 |
| 2 | 2026-10-19 11:12:00 | Ciprofloxacino | 1 |
| 2 | 2026-10-19 11:12:00 | Gabapentina | 1 |

Comprobación: Las dos claves foráneas conservan las 2311 líneas de venta.

### Conjuntos

## 15. ¿Qué productos se adquirieron o vendieron?

~~~sql
SELECT producto_id FROM detalle_compra UNION SELECT producto_id FROM detalle_venta ORDER BY producto_id;
~~~

**477 filas** · [CSV](evidencias/15.csv)

| producto_id |
| --- |
| 2 |
| 3 |
| 4 |
| 5 |
| 6 |

Comprobación: UNION elimina las repeticiones de ambas listas.

## 16. ¿Qué productos comprados carecen de ventas?

~~~sql
SELECT producto_id FROM detalle_compra EXCEPT SELECT producto_id FROM detalle_venta ORDER BY producto_id;
~~~

**19 filas** · [CSV](evidencias/16.csv)

| producto_id |
| --- |
| 41 |
| 138 |
| 153 |
| 159 |
| 195 |

Comprobación: Se eliminan todos los identificadores presentes en ventas.

### Subconsultas WHERE

## 17. ¿Qué artículos cuestan más que la media?

~~~sql
SELECT id,nombre FROM producto WHERE precioventa>(SELECT avg(precioventa) FROM producto) ORDER BY id;
~~~

**170 filas** · [CSV](evidencias/17.csv)

| id | nombre |
| --- | --- |
| 7 | Adalat Oros |
| 9 | Adimod |
| 10 | Afumix |
| 30 | Alevian Duo |
| 31 | Alevian Duo |

Comprobación: El umbral es la media sin redondear de la consulta 06.

## 18. ¿Cuáles requieren receta?

~~~sql
SELECT id,nombre FROM producto WHERE id IN (SELECT producto_id FROM medicamento WHERE requierereceta) ORDER BY id;
~~~

**221 filas** · [CSV](evidencias/18.csv)

| id | nombre |
| --- | --- |
| 1 | A.s.cor |
| 3 | Aciclovir |
| 4 | Aciclovir |
| 5 | Acido Fólico |
| 9 | Adimod |

Comprobación: Se cotejan los identificadores con la marca verdadera de medicamento.

## 19. ¿Qué artículos cuestan más que todos los de categoría 1?

~~~sql
SELECT id FROM producto WHERE precioventa>ALL (SELECT precioventa FROM producto WHERE categoria_id=1) ORDER BY id;
~~~

**108 filas** · [CSV](evidencias/19.csv)

| id |
| --- |
| 31 |
| 32 |
| 41 |
| 43 |
| 44 |

Comprobación: La categoría 1 contiene precios no nulos. Superarlos todos equivale a superar su máximo.

### Tablas derivadas

## 20. ¿Cuál es la media de unidades disponibles por producto con lotes?

~~~sql
SELECT round(avg(stock),2) AS media FROM (SELECT producto_id,sum(disponibles) AS stock FROM lote GROUP BY producto_id) s;
~~~

**1 filas** · [CSV](evidencias/20.csv)

| media |
| --- |
| 143.96 |

Comprobación: La suma de unidades se divide entre el número de artículos con lote.

## 21. ¿Cuántas categorías tienen cada tamaño de catálogo representado?

~~~sql
SELECT n,count(*) AS categorias FROM (SELECT categoria_id,count(*) AS n FROM producto GROUP BY categoria_id) s GROUP BY n ORDER BY n;
~~~

**14 filas** · [CSV](evidencias/21.csv)

| n | categorias |
| --- | --- |
| 1 | 3 |
| 2 | 2 |
| 4 | 1 |
| 5 | 1 |
| 6 | 2 |

Comprobación: La suma de cada tamaño por su frecuencia debe dar 490.

### Correlacionadas

## 22. ¿Qué productos figuran en alguna compra con más de una unidad?

~~~sql
SELECT p.id FROM producto p WHERE EXISTS (SELECT 1 FROM detalle_compra d WHERE d.producto_id=p.id AND d.cantidad>1) ORDER BY p.id;
~~~

**393 filas** · [CSV](evidencias/22.csv)

| id |
| --- |
| 2 |
| 3 |
| 4 |
| 5 |
| 6 |

Comprobación: EXISTS exige una línea de más de una unidad para el mismo producto.

## 23. ¿Qué categorías siguen sin productos?

~~~sql
SELECT c.id,c.nombre FROM categoria c WHERE NOT EXISTS (SELECT 1 FROM producto p WHERE p.categoria_id=c.id) ORDER BY c.id;
~~~

**0 filas** · [CSV](evidencias/23.csv)

| id | nombre |
| --- | --- |

Comprobación: Un identificador de categoría presente en producto queda excluido.

## 24. ¿Qué compras con detalle incluyen todos los productos con receta?

~~~sql
SELECT DISTINCT d.compra_id FROM detalle_compra d WHERE NOT EXISTS (SELECT 1 FROM medicamento m WHERE m.requierereceta AND NOT EXISTS (SELECT 1 FROM detalle_compra x WHERE x.compra_id=d.compra_id AND x.producto_id=m.producto_id)) ORDER BY d.compra_id;
~~~

**0 filas** · [CSV](evidencias/24.csv)

| compra_id |
| --- |

Comprobación: Se comprueba si falta algún medicamento requerido en cada compra. Véase T5.

### CTE y ventanas

## 25. ¿Qué artículos tienen una existencia total superior a diez?

~~~sql
WITH stock AS (SELECT producto_id,sum(disponibles) AS unidades FROM lote GROUP BY producto_id) SELECT * FROM stock WHERE unidades>10 ORDER BY producto_id;
~~~

**333 filas** · [CSV](evidencias/25.csv)

| producto_id | unidades |
| --- | --- |
| 2 | 114 |
| 3 | 31 |
| 4 | 138 |
| 5 | 326 |
| 6 | 105 |

Comprobación: Se suman todos los lotes antes de aplicar el umbral de diez.

## 26. ¿Cómo se ordenan los artículos por precio dentro de su categoría?

~~~sql
SELECT categoria_id,id,precioventa,dense_rank() OVER (PARTITION BY categoria_id ORDER BY precioventa DESC) AS posicion FROM producto ORDER BY categoria_id,posicion,id;
~~~

**490 filas** · [CSV](evidencias/26.csv)

| categoria_id | id | precioventa | posicion |
| --- | --- | --- | --- |
| 1 | 427 | 911.5 | 1 |
| 1 | 446 | 764 | 2 |
| 1 | 456 | 338 | 3 |
| 1 | 318 | 219 | 4 |
| 1 | 435 | 217.5 | 5 |

Comprobación: Los empates comparten puesto y el rango se reinicia por categoría.

## 27. ¿Cuánto se había vendido al cierre de cada operación?

~~~sql
SELECT id,total,sum(total) OVER (ORDER BY fechahora,id ROWS UNBOUNDED PRECEDING) AS acumulado FROM venta WHERE estado='COMPLETADA' ORDER BY fechahora,id;
~~~

**972 filas** · [CSV](evidencias/27.csv)

| id | total | acumulado |
| --- | --- | --- |
| 136 | 241 | 241 |
| 493 | 72.45 | 313.45 |
| 223 | 52 | 365.45 |
| 68 | 215.76 | 581.21 |
| 916 | 1051.74 | 1632.95 |

Comprobación: El último acumulado equivale a la suma de ventas completadas. El ID desempata fechas.

