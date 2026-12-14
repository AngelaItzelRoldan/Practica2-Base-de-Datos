# Práctica 5: DML e integridad referencial

| Ejercicio | Documento | Scripts y evidencias |
|---|---|---|
| 2.1 Llaves foráneas del proyecto propio | `referencias.md` | `../practica4/migraciones/002-referencias.sql` |
| 2.2 Acciones referenciales y su justificación | `referencias.md` | (mismo archivo; tabla de las 10 FK con `ON DELETE` y `ON UPDATE`) |
| 2.3 Pruebas referenciales | `pruebas-referenciales.md` | `sql/pruebas-referenciales.sql`, `evidencias/salida-pruebas-referenciales.txt` |
| 2.4 Edición de valores y transacciones | `edicion-de-valores.md` | `sql/edicion-de-valores*.sql`, `evidencias/salida-edicion-*.txt` |
| 2.5 Integridad del almacén asignado | `integridad-almacen.md` | `sql/integridad-almacen.sql`, `evidencias/salida-integridad-almacen.txt` |
| 2.6 Relación individual | `integrantes/ValeAR1.md` | (usa los casos R8, R9 y R10 de 2.3) |

Los scripts de farmacia se corren sobre la base poblada con `practica4/poblar/cargar.sh`:
`psql -d farmacia -f practica5/sql/<script>.sql`. El de integridad se corre en el almacén de agua:
`docker exec -i data_warehouse_cdmx psql -U postgres -d data_warehouse < practica5/sql/integridad-almacen.sql`.
