# Proyecto asignado: carga y restricciones del almacén de agua (1.7)

Almacén: `warehouse/` del repositorio *Data_Warehouse_IJCOPI* (fork propio, contenedor `data_warehouse_cdmx`, base `data_warehouse`).

## 1.7.1 Script de carga

`proyecto-asignado/cargar-agua.sh` ejecuta, en orden y en una sola transacción, los scripts que ya trae el repositorio
(`ddl/0_schema.sql`, `etl/1_copy.sql`, `etl/2_dim.sql`, `etl/2_geo.sql` y `etl/3_fact.sql`).

```bash
REPO_AGUA=/ruta/a/Data_Warehouse_IJCOPI/warehouse PGHOST=localhost PGPORT=5434 PGUSER=postgres \
PGPASSWORD=... PGDATABASE=data_warehouse ./proyecto-asignado/cargar-agua.sh
```

| Requisito | Cómo se cumple |
|---|---|
| Un solo comando | Una sola orden carga todo. |
| Repetible | Empieza con `DROP SCHEMA public CASCADE`; correrlo dos veces deja la base igual. |
| En orden | Esquema, staging, dimensiones, hechos. |
| Todo o nada | `psql --single-transaction`: si algo falla, no queda nada a medias. |
| Cuenta lo insertado y lo rechazado | Informe final (abajo). |
| Sin credenciales | Todo por variables de entorno. |
| Carga masiva | `\copy` (COPY) hacia staging; el repositorio original usaba `COPY` del servidor con rutas dentro del contenedor. |

Salida real (`proyecto-asignado/salida-carga-agua.txt`):

| Tabla | Filas |
|---|---|
| `dim_tiempo` | 181 |
| `dim_ubicacion` | 1,553 |
| `dim_indice_des` | 4 |
| `fact_consumo_agua` | 70,886 |
| `fact_clima` | 181 |

| Origen | Leídas | Insertadas | Rechazadas |
|---|---|---|---|
| `consumo_agua_historico_2019.csv` → `fact_consumo_agua` | 71,102 | 70,886 | 216 |
| `open-meteo…csv` (días) → `fact_clima` | 181 | 181 | 0 |

**Por qué se rechazan 216:** esas filas del archivo traen `colonia` y `alcaldia` vacías (`NA`), así que no encuentran su ubicación en el
`JOIN` de `3_fact.sql`. Se comprobó leyendo el archivo: exactamente 216 filas con ambos campos vacíos.

## 1.7.2 Comparación con el artículo

| Dato | Almacén | Artículo |
|---|---|---|
| Filas de consumo en el archivo | 71,102 | [PENDIENTE: pega la cifra del artículo] |
| Filas de consumo cargadas | 70,886 | [PENDIENTE] |
| Colonias (ubicaciones) | 1,553 | [PENDIENTE] |
| Niveles de desarrollo | 4 | [PENDIENTE] |

[PENDIENTE: usa los resultados de las consultas de conteo y de las alcaldías con más consumo que ya corriste en el contenedor.]

## 1.7.3 Tres restricciones nuevas

Se probaron sobre **copias** (tablas temporales), sin tocar el almacén. Script: `restricciones-nuevas.sql`; salida: `salida-restricciones-nuevas.txt`.

| # | Tipo | Restricción | Regla del negocio | ¿La cumplen los datos? |
|---|---|---|---|---|
| 1 | `CHECK` | `ck_consumo_no_negativo` en `fact_consumo_agua`: `consumo_total >= 0` | El agua consumida no puede ser negativa. | Sí, se agregó sin error |
| 2 | `NOT NULL` | `dim_ubicacion.colonia` y `alcaldia` | Toda ubicación se identifica con colonia y alcaldía. | Sí, no hay vacíos |
| 3 | `UNIQUE` | `uq_indice_des` en `dim_indice_des.indice_des` | Cada nivel de desarrollo aparece una sola vez. | Sí, hay 4 niveles distintos |

Intentos de violarlas (mensajes reales):

```
ERROR:  new row for relation "fact_copia" violates check constraint "ck_consumo_no_negativo"
DETAIL:  Failing row contains (null, 1, 1, 1, null, null, null, null, -50, null, null, null).

ERROR:  null value in column "colonia" of relation "ubic_copia" violates not-null constraint
DETAIL:  Failing row contains (null, Coyoacan, null, null, null).

ERROR:  duplicate key value violates unique constraint "uq_indice_des"
DETAIL:  Key (indice_des)=(ALTO) already exists.
```

Se probó también un `UNIQUE (id_tiempo, id_ubicacion)` en los hechos y **no es posible**: hay 4,133 combinaciones repetidas
(ver `practica5/integridad-almacen.md`).

[PENDIENTE: agrega tus capturas de pantalla (consulta en pgAdmin y consola) de cada restricción.]
