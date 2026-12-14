# 3.4 · Agua CDMX

Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

## A1. ¿Cuánto se consumió por bimestre y cuál fue el acumulado?

~~~sql
WITH b AS (SELECT anio,bimestre,sum(consumo_total) AS total FROM fact_consumo_agua JOIN dim_tiempo USING(id_tiempo) GROUP BY anio,bimestre) SELECT anio,bimestre,round(total,2) AS consumo,round(sum(total) OVER (PARTITION BY anio ORDER BY bimestre),2) AS acumulado FROM b ORDER BY anio,bimestre;
~~~

**3 filas** · [CSV](evidencias/A1.csv)

| anio | bimestre | consumo | acumulado |
| --- | --- | --- | --- |
| 2019 | 1 | 37663466.69 | 37663466.69 |
| 2019 | 2 | 41519580.96 | 79183047.65 |
| 2019 | 3 | 41174097.68 | 120357145.33 |

## A2. ¿Qué alcaldías registraron más consumo?

~~~sql
WITH a AS (SELECT alcaldia,sum(consumo_total) AS total FROM fact_consumo_agua JOIN dim_ubicacion USING(id_ubicacion) GROUP BY alcaldia) SELECT alcaldia,round(total,2) AS consumo,dense_rank() OVER (ORDER BY total DESC) AS puesto FROM a ORDER BY puesto,alcaldia;
~~~

**16 filas** · [CSV](evidencias/A2.csv)

| alcaldia | consumo | puesto |
| --- | --- | --- |
| CUAUHTEMOC | 18401765.79 | 1 |
| MIGUEL HIDALGO | 14490397.15 | 2 |
| BENITO JUAREZ | 13780118.64 | 3 |
| GUSTAVO A. MADERO | 13480100.57 | 4 |
| ALVARO OBREGON | 9608545.2 | 5 |
| AZCAPOTZALCO | 8969567.32 | 6 |
| IZTAPALAPA | 8313477.95 | 7 |
| COYOACAN | 7687908.29 | 8 |
| VENUSTIANO CARRANZA | 7169204.79 | 9 |
| IZTACALCO | 6260630.65 | 10 |
| TLALPAN | 4969014.65 | 11 |
| CUAJIMALPA DE MORELOS | 2945010.61 | 12 |
| XOCHIMILCO | 2034878.27 | 13 |
| LA MAGDALENA CONTRERAS | 1271477.56 | 14 |
| TLAHUAC | 829636.01 | 15 |
| MILPA ALTA | 145411.88 | 16 |

## A3. ¿Cuántas mediciones hay por nivel de desarrollo?

~~~sql
SELECT indice_des,count(*) AS mediciones,round(avg(consumo_total),2) AS media FROM fact_consumo_agua JOIN dim_indice_des USING(id_indice_des) GROUP BY indice_des ORDER BY indice_des;
~~~

**4 filas** · [CSV](evidencias/A3.csv)

| indice_des | mediciones | media |
| --- | --- | --- |
| ALTO | 15495 | 2191.81 |
| BAJO | 29164 | 1476.83 |
| MEDIO | 9748 | 1362.31 |
| POPULAR | 16479 | 1823.22 |


### Comparación

El [tablero](https://github.com/gabrielhuav/Data_Warehouse_static/blob/b9366f0014b5bfc401b927f318daaab6f4bc2163/index.html) agrupa por año y bimestre. A1 reproduce los tres bimestres de 2019 documentados; el acumulado añade los periodos anteriores. A2 reúne las 16 alcaldías y ordena los totales, con el mismo alcance territorial del tablero sin filtros. A3 suma 70 886 mediciones, la cifra de la tabla de hechos publicada en el [informe original](https://github.com/gabrielhuav/Data_Warehouse_static/tree/b9366f0014b5bfc401b927f318daaab6f4bc2163). Las 71 102 filas de origen incluyen 216 que no pasan todas las reuniones del ETL. Los promedios por nivel ponderan cada medición por igual. Un filtro de colonia, periodo o desarrollo altera el universo de comparación. El control de cobertura no certifica por sí solo cada importe del tablero.
