# Roles y permisos (1.6)

Principio: cada quien recibe solo lo que necesita. Los roles se crean en `permisos.sql`, que el cargador ejecuta al final.
Las contraseñas no están en el repositorio: llegan por variables de entorno (`FARMACIA_ADMIN_PASSWORD`, `FARMACIA_APP_PASSWORD`
y `FARMACIA_CONSULTA_PASSWORD`).

## Los tres roles

| Rol | Quién lo usa | Qué puede hacer |
|---|---|---|
| `farmacia_consulta` | Gerencia y auditoría | Solo leer (`SELECT`) todas las tablas. |
| `farmacia_app` | La caja y el almacén (la aplicación) | Leer todo. Insertar y actualizar solo lo operativo: `venta`, `detalle_venta`, `compra`, `detalle_compra` y `lote`. No borra nada. |
| `farmacia_admin` | Quien administra | Todos los privilegios sobre tablas y secuencias. |

La app no escribe en el catálogo (`categoria`, `fabricante`, `producto`, `medicamento`, `otro_producto`): cambiar un precio o dar
de alta un producto es trabajo del administrador. Tampoco borra: una venta se anula cambiando su `estado` a `ANULADA`.

## Matriz de permisos

S = `SELECT`, I = `INSERT`, U = `UPDATE`, D = `DELETE`.

| Tabla | `farmacia_consulta` | `farmacia_app` | `farmacia_admin` |
|---|:---:|:---:|:---:|
| categoria | S | S | S I U D |
| fabricante | S | S | S I U D |
| producto | S | S | S I U D |
| medicamento | S | S | S I U D |
| otro_producto | S | S | S I U D |
| compra | S | S I U | S I U D |
| detalle_compra | S | S I U | S I U D |
| lote | S | S I U | S I U D |
| venta | S | S I U | S I U D |
| detalle_venta | S | S I U | S I U D |

Además `farmacia_app` tiene `USAGE` en las secuencias, para que los `INSERT` generen sus ids. A `PUBLIC` se le quitó `CREATE`
sobre el esquema.

## SQL

```sql
CREATE ROLE farmacia_admin    LOGIN PASSWORD '...';  -- la contraseña viene de una variable de entorno
CREATE ROLE farmacia_app      LOGIN PASSWORD '...';
CREATE ROLE farmacia_consulta LOGIN PASSWORD '...';

REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO farmacia_consulta;

GRANT SELECT ON ALL TABLES IN SCHEMA public TO farmacia_app;
GRANT INSERT, UPDATE ON venta, detalle_venta, compra, detalle_compra, lote TO farmacia_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO farmacia_app;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO farmacia_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO farmacia_admin;
```

El archivo completo es `permisos.sql`.

## Pruebas

Se ejecutaron con `pruebas/pruebas-permisos.sh` (salida completa en `pruebas/salida-permisos.txt`).

| Rol | Intento | Respuesta del gestor |
|---|---|---|
| `farmacia_consulta` | `SELECT count(*) FROM producto;` | `490` (permitido) |
| `farmacia_consulta` | `INSERT INTO categoria (nombre) VALUES ('X');` | `ERROR:  permission denied for table categoria` |
| `farmacia_consulta` | `UPDATE producto SET precioventa = 1 WHERE id = 1;` | `ERROR:  permission denied for table producto` |
| `farmacia_consulta` | `DELETE FROM venta WHERE id = 1;` | `ERROR:  permission denied for table venta` |
| `farmacia_app` | `SELECT count(*) FROM otro_producto;` | `45` (permitido) |
| `farmacia_app` | `INSERT INTO venta (subtotal, total) VALUES (10, 10);` | permitido (devolvió el id nuevo; se deshizo con `ROLLBACK`) |
| `farmacia_app` | `UPDATE lote SET disponibles = disponibles WHERE producto_id = 1;` | permitido |
| `farmacia_app` | `UPDATE producto SET precioventa = 1 WHERE id = 1;` | `ERROR:  permission denied for table producto` |
| `farmacia_app` | `INSERT INTO fabricante (nombre) VALUES ('Lab X');` | `ERROR:  permission denied for table fabricante` |
| `farmacia_app` | `DELETE FROM venta WHERE id = 1;` | `ERROR:  permission denied for table venta` |
| `farmacia_app` | `DROP TABLE venta;` | `ERROR:  must be owner of table venta` |
| `farmacia_admin` | insertar y borrar una categoría de prueba | permitido, sin errores |

## Quién carga los datos

El cargador (`poblar/cargar.sh`) usa la conexión de quien lo ejecuta (`PGUSER`), que debe poder crear el esquema y los roles.
No usa `farmacia_app` porque ese rol no puede escribir en el catálogo ni crear tablas, y esa es justo su gracia.
