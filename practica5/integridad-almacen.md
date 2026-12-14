# Integridad del almacén asignado (2.5)

Almacén revisado: `warehouse/` del repositorio *Data_Warehouse_IJCOPI* (consumo de agua en CDMX), base `data_warehouse` en el contenedor
`data_warehouse_cdmx`. Script: `practica5/sql/integridad-almacen.sql`; salida completa: `practica5/evidencias/salida-integridad-almacen.txt`.

## 2.5.1 Tabla de hechos, dimensiones y granularidad

Es un esquema en estrella: las tablas de hechos guardan las mediciones y las dimensiones dicen cuándo, dónde y de qué tipo.

| Tabla | Papel | Qué guarda | Filas |
|---|---|---|---|
| `fact_consumo_agua` | Hechos | Consumo de agua (total y promedio doméstico, no doméstico y mixto) | 70,886 |
| `fact_clima` | Hechos | Temperatura, humedad y lluvia de un día | 181 |
| `dim_tiempo` | Dimensión | Fecha, año, mes, día y bimestre | 181 |
| `dim_ubicacion` | Dimensión | Alcaldía y colonia (con coordenadas) | 1,553 |
| `dim_indice_des` | Dimensión | Nivel de desarrollo: ALTO, MEDIO, BAJO, POPULAR | 4 |
| `dim_ubicacion_adyacencia` | Apoyo | Pares de colonias vecinas y su distancia en km | 27,030 |

**Granularidad de `fact_clima`:** un renglón es **un día** (181 días, una fila por día).

**Granularidad de `fact_consumo_agua`:** un renglón es **un registro de consumo de agua de un bimestre, ubicado en una colonia y clasificado con
un nivel de desarrollo**. No es "una fila por colonia y bimestre", y se comprobó con consultas:

| Revisión | Resultado |
|---|---|
| Fechas distintas en los hechos | 3 (tres bimestres) |
| Ubicaciones distintas | 1,553 |
| Filas | 70,886, es decir, en promedio unas 15 por colonia y fecha |
| Combinaciones (colonia, fecha, nivel) con más de una fila | 8,132; el máximo es 111 filas en una sola combinación |
| Filas con todas las medidas idénticas a otra | 2,490 |

Ejemplo real: Lomas de Chapultepec en un solo bimestre trae varias filas del mismo nivel con consumos distintos (129.32, 140.91, 335.50…).
El archivo original no trae una columna que distinga esos registros (por ejemplo, manzana o toma), así que **no se puede saber desde los datos
qué representa cada uno ni si los 2,490 repetidos son duplicados o registros distintos con el mismo valor**. Es una pregunta para el
profesor o para el autor del repositorio. Por esa razón no se propone un `UNIQUE` sobre (colonia, fecha): fallaría con los datos actuales.

## 2.5.2 ¿Están declaradas las llaves foráneas? ¿Hay huérfanos?

Sí están declaradas entre hechos y dimensiones (consulta a `pg_constraint`):

| Tabla | Llaves foráneas declaradas |
|---|---|
| `fact_consumo_agua` | `id_tiempo` → `dim_tiempo`, `id_ubicacion` → `dim_ubicacion`, `id_indice_des` → `dim_indice_des` |
| `fact_clima` | `id_tiempo` → `dim_tiempo` |
| `dim_ubicacion_adyacencia` | **ninguna** (no tiene restricciones de ningún tipo) |

Búsqueda de huérfanos con `LEFT JOIN … IS NULL` (hechos que apuntan a una dimensión que no existe):

```sql
SELECT count(*) FROM fact_consumo_agua f
LEFT JOIN dim_ubicacion u ON u.id_ubicacion = f.id_ubicacion WHERE u.id_ubicacion IS NULL;
-- (igual para dim_tiempo y dim_indice_des, y para fact_clima contra dim_tiempo)
```

| Revisión | Resultado |
|---|---|
| Consumo sin ubicación / sin tiempo / sin nivel | 0 / 0 / 0 |
| Clima sin tiempo | 0 |
| Hechos de consumo con alguna llave vacía (una FK acepta `NULL` si la columna no es `NOT NULL`) | 0 |
| Adyacencias con origen inexistente / vecino inexistente | 0 / 0 |

No hay huérfanos. Pero ojo: las llaves foráneas no son la única razón. El `INSERT` de `etl/3_fact.sql` usa `JOIN`, así que una fila del archivo
que no encuentra su dimensión **se descarta sin avisar**. Pasó con 216 de las 71,102 filas del archivo de consumo (traían colonia y alcaldía
vacías): entraron 70,886. La integridad se mantiene, pero a costa de perder filas en silencio.

## 2.5.3 Llaves en una copia, y por qué un almacén las omite

`dim_ubicacion_adyacencia` es la única tabla sin llaves: la crea un `CREATE TABLE AS` en `etl/2_geo.sql`, que no copia restricciones. Se agregaron
en una **copia** (dentro de `BEGIN … ROLLBACK`, la base quedó intacta):

```sql
CREATE TABLE ady_copia AS TABLE dim_ubicacion_adyacencia;
ALTER TABLE ady_copia ADD CONSTRAINT fk_ady_origen FOREIGN KEY (id_origen) REFERENCES dim_ubicacion (id_ubicacion);
ALTER TABLE ady_copia ADD CONSTRAINT fk_ady_vecino FOREIGN KEY (id_vecino) REFERENCES dim_ubicacion (id_ubicacion);
```

Las dos se agregaron sin error con los 27,030 pares: **los datos las cumplen**. Para comprobar que funcionan, se intentó insertar un origen
inexistente y el gestor respondió:

```
ERROR:  insert or update on table "ady_copia" violates foreign key constraint "fk_ady_origen"
DETAIL:  Key (id_origen)=(999999) is not present in table "dim_ubicacion".
```

**Por qué un almacén omite las llaves a propósito.** Un almacén se carga en bloque (aquí, 71,102 filas de golpe) desde un proceso de carga (ETL) que
ya valida los datos, y después casi no se modifica. Una llave foránea revisa cada fila al insertar, y con millones de filas eso hace más lenta
la carga sin aportar mucho si el ETL ya garantiza las llaves.

**Qué riesgo corre.** Si el ETL falla o cambia, nadie más protege los datos: pueden entrar hechos que apunten a una colonia o una fecha que no
existe (huérfanos) y las consultas con `JOIN` los ocultarían, dando totales incorrectos sin ningún error. Con llaves, el gestor rechaza esa
fila de inmediato. En este almacén los hechos sí las declaran (decisión acertada); lo que falta es en la tabla de adyacencia.

## Propuestas de mejora

1. Declarar en `dim_ubicacion_adyacencia` las dos llaves foráneas hacia `dim_ubicacion` (probadas arriba).
2. Agregar `NOT NULL` a las llaves foráneas de los hechos.
3. Guardar en una tabla de rechazos las filas que el `JOIN` descarta, en vez de perderlas en silencio.
4. Aclarar la granularidad con una columna que distinga los registros de una misma colonia.
