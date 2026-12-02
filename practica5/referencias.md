# Llaves foráneas de la farmacia (2.1 y 2.2)

Una llave foránea (FK) hace que una columna solo acepte valores que ya existen en otra tabla. Las acciones `ON DELETE` y
`ON UPDATE` dicen qué pasa con las filas hijas cuando se borra o cambia la fila padre. Cada FK tiene su razón también como
comentario en la base (`\d+` o `pg_description`), puesto por `migraciones/002-referencias.sql`.

## Qué es llave foránea y qué no

Las relaciones del modelo (categoría–producto, fabricante–producto, etc.) se vuelven llaves foráneas **solo cuando una tabla guarda
el id de otra**. Las relaciones muchos a muchos (compra–producto y venta–producto) no son una FK: se convierten en una tabla
intermedia (`detalle_compra`, `detalle_venta`) que sí tiene dos FK. La especialización de `producto` en `medicamento` y
`otro_producto` usa la llave primaria del hijo como FK al padre.

## Las 10 llaves foráneas

| Tabla hija | Columna(s) | Padre | ¿Acepta vacío? | `ON DELETE` | `ON UPDATE` | Por qué |
|---|---|---|---|---|---|---|
| `producto` | `categoria_id` | `categoria(id)` | No | RESTRICT | CASCADE | No se borra una categoría con productos; si cambia su id, los productos la siguen. |
| `producto` | `fabricante_id` | `fabricante(id)` | No | RESTRICT | CASCADE | No se borra un fabricante con productos (se marca `INACTIVO`). |
| `medicamento` | `producto_id` | `producto(id)` | No | CASCADE | CASCADE | El medicamento es parte del producto: sin producto no existe. |
| `otro_producto` | `producto_id` | `producto(id)` | No | CASCADE | CASCADE | Igual que medicamento. |
| `detalle_compra` | `compra_id` | `compra(id)` | No | CASCADE | CASCADE | Las líneas son parte de la compra. Si ya hay lotes de esa compra, el RESTRICT de `lote` impide el borrado. |
| `detalle_compra` | `producto_id` | `producto(id)` | No | RESTRICT | CASCADE | Un producto comprado alguna vez no se borra (historial). |
| `lote` | `producto_id` | `producto(id)` | No | RESTRICT | CASCADE | No se borra un producto con lotes en almacén. |
| `lote` | `(compra_id, producto_id)` | `detalle_compra(compra_id, producto_id)` | **Sí** | RESTRICT | CASCADE | Une el lote con la línea de compra que lo originó. Si `compra_id` es vacío (inventario inicial) la FK no se revisa. |
| `detalle_venta` | `venta_id` | `venta(id)` | No | CASCADE | CASCADE | Las líneas son parte del ticket. |
| `detalle_venta` | `producto_id` | `producto(id)` | No | RESTRICT | CASCADE | Un producto vendido alguna vez no se borra (historial de ventas). |

Regla de decisión: **CASCADE** cuando el hijo es una parte del padre y no tiene sentido solo; **RESTRICT** cuando el hijo es historial
o inventario que no se debe perder. No se usó `SET NULL`: en `lote`, poner `compra_id` en vacío con una FK compuesta también
dejaría vacío o inválido `producto_id`, que es parte de la llave primaria.

## Reglas que una FK no puede expresar

La especialización de `producto` es **disjunta y total**: un producto es medicamento o es otro producto, nunca los dos ni ninguno.
Eso lo cuidan disparadores en `002-referencias.sql`:

- `tg_medicamento_disjunto` y `tg_otro_producto_disjunto` (inmediatos): rechazan que el mismo producto esté en las dos tablas.
- `tg_producto_total` (diferido al `COMMIT`): rechaza un producto que quede sin subtipo. Es diferido para poder insertar primero el
  producto y luego su subtipo en la misma transacción.

## Índices en las FK

PostgreSQL no crea índices en las columnas hijas. Se agregaron `ix_producto_categoria`, `ix_producto_fabricante`,
`ix_detalle_compra_prod`, `ix_detalle_venta_prod` e `ix_lote_compra_producto`; sin ellos, cada `DELETE` o `UPDATE` en la tabla padre
recorre completa la tabla hija para buscar referencias.

Las pruebas de cada FK están en `pruebas-referenciales.md`.
