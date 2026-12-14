# 2.6 Relación individual: lote ↔ detalle_compra (llave foránea compuesta con vacío permitido)

[PENDIENTE: confirma con tus compañeros que ninguno eligió esta relación; se pide una distinta por integrante.]

## Qué relación es

Un **lote** es una caja o grupo de cajas de un producto que llegó junta, con su número y su fecha de caducidad. Casi siempre llegó en
una compra, así que `lote` apunta a la línea de compra donde llegó: `detalle_compra`.

Esa línea se identifica con **dos** columnas (la compra y el producto), por eso la llave foránea es compuesta:

```sql
FOREIGN KEY (compra_id, producto_id) REFERENCES detalle_compra (compra_id, producto_id)
  ON DELETE RESTRICT ON UPDATE CASCADE
```

## Qué la hace especial

1. **Es compuesta:** no basta con que exista la compra ni con que exista el producto; debe existir esa pareja. Si el lote dice
   «compra 2, producto 140» pero la compra 2 no incluyó ese producto, se rechaza.
2. **Acepta vacío en `compra_id`:** hay lotes que no vienen de una compra (inventario inicial). Con `compra_id` vacío, PostgreSQL no
   revisa la FK (así funciona `MATCH SIMPLE`, que es el comportamiento normal). `producto_id` no queda vacío porque es parte de la
   llave primaria del lote.
3. **`ON DELETE RESTRICT`:** no se puede borrar una línea de compra que ya originó un lote, porque se perdería de dónde vino ese lote.

## Pruebas (mensajes reales)

| Caso | Qué pasó |
|---|---|
| Lote con una compra donde ese producto no está | `ERROR:  insert or update on table "lote" violates foreign key constraint "fk_lote_dcompra"` y `DETAIL:  Key (compra_id, producto_id)=(2, 140) is not present in table "detalle_compra".` |
| Lote con `compra_id` vacío | Se inserta (inventario inicial). |
| Borrar una compra que ya tiene lotes | La compra intenta borrar sus líneas (`CASCADE`), pero `lote` lo bloquea: `ERROR:  update or delete on table "detalle_compra" violates foreign key constraint "fk_lote_dcompra" on table "lote"` y `DETAIL:  Key (compra_id, producto_id)=(1, 140) is still referenced from table "lote".` |

Los casos completos están en `pruebas-referenciales.md` (R8, R9 y R10).

## Por qué lo diseñamos así

Se podría haber puesto `ON DELETE SET NULL` para dejar el lote sin compra al borrarla, pero con una llave compuesta el gestor pondría
en vacío también `producto_id`, que es parte de la llave primaria, y eso no se puede. Además, perder el origen de un lote
farmacéutico es peligroso (trazabilidad sanitaria), así que se prefiere impedir el borrado.

[PENDIENTE: repasa esto con tus palabras; en clase te piden explicarla y modificarla.]
