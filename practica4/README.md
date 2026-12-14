# Práctica 4 y 5: farmacia (proyecto propio) y almacén de agua (proyecto asignado)

## Cargar la base de la farmacia con una sola orden

Requisitos: PostgreSQL 16 y el cliente `psql`. Las credenciales van en variables de entorno, no en el repositorio.

```bash
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=...   PGDATABASE=farmacia
export FARMACIA_ADMIN_PASSWORD=... FARMACIA_APP_PASSWORD=... FARMACIA_CONSULTA_PASSWORD=...
./poblar/cargar.sh
```

Qué hace, en una sola transacción (si algo falla no queda nada a medias): borra y recrea el esquema `public`, aplica
`migraciones/000-esquema.sql`, `001-dominios.sql` y `002-referencias.sql` en orden, carga los 10 CSV de `datos/limpio/` y crea los roles
de `permisos.sql`. Al final imprime cuántas filas se leyeron, insertaron y rechazaron por tabla, y por qué restricción. Se puede
repetir las veces que se quiera.

| Variable opcional | Efecto |
|---|---|
| `PERMITIR_RECHAZOS=1` | Carga las filas válidas y reporta las rechazadas. Sin ella, cualquier fila rechazada deshace toda la carga. |
| `HASTA_MIGRACION=0` | Aplica solo el esquema original, para ver qué rechazaría antes de migrar. |

El detalle de la carga masiva está en `poblar/cargar.sql` (tablas de paso, `\copy` y carga fila por fila para poder contar rechazos).
`poblar/comparar-carga.sh` compara tiempos: con 100,000 filas, un `INSERT` por fila tardó 6.8 s y un solo `COPY`, 0.15 s
(`pruebas/salida-comparar-carga.txt`; la medida incluye el arranque de `psql`).

## Qué hay en cada carpeta

| Ruta | Contenido |
|---|---|
| `dominios.md`, `fuente.md`, `pruebas-dominio.md`, `permisos.md` | Documentos de la práctica 4 |
| `migraciones/` | `000-esquema.sql`, `001-dominios.sql`, `002-referencias.sql` |
| `datos/crudo/` | Datos originales (COFEPRIS, PROFECO, grupos terapéuticos) |
| `datos/limpio/` | CSV que carga el script (reales y generados) |
| `poblar/` | `cargar.sh`, `cargar.sql`, `preparar_datos.py`, `generar_sintetico.py`, `crear_grupos.py`, `comparar-carga.sh` |
| `pruebas/` | Scripts de pruebas y sus salidas completas |
| `proyecto-asignado/` | Carga del almacén de agua (`cargar-agua.sh`) y sus 3 restricciones nuevas |
| `../practica5/` | `referencias.md`, `pruebas-referenciales.md`, `edicion-de-valores.md`, `integridad-almacen.md`, `integrantes/`, `sql/`, `evidencias/` |

## Declaración de uso de IA generativa

Parte del código, de los scripts y de la redacción se elaboró con ayuda de un asistente de IA generativa (Claude). Los resultados se
ejecutaron y revisaron por la integrante responsable.
