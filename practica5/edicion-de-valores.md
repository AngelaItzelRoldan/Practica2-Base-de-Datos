# Edición de valores y transacciones (2.4)

Se probó `UPDATE`, `BEGIN`/`COMMIT`/`ROLLBACK` y `SAVEPOINT` sobre la base poblada (script `practica5/sql/edicion-de-valores.sql`,
salida completa en `practica5/evidencias/salida-edicion-de-valores.txt`). Todo se revierte al final para no alterar los datos.

## E1 UPDATE simple con WHERE: subir 10 % el precio de un producto

```sql
BEGIN;
SELECT id, nombre, precioventa FROM producto WHERE id = :p;
UPDATE producto SET precioventa = round(precioventa * 1.10, 2) WHERE id = :p;
SELECT id, nombre, precioventa FROM producto WHERE id = :p;
ROLLBACK;
```

```
 id | nombre  | precioventa 
----+---------+-------------
  1 | A.s.cor |      424.00
(1 row)
 id | nombre  | precioventa 
----+---------+-------------
  1 | A.s.cor |      466.40
(1 row)
```

## E2 UPDATE rechazado por restriccion: dejar el precio en negativo

```sql
UPDATE producto SET precioventa = -5 WHERE id = :p;
```

```
ERROR:  new row for relation "producto" violates check constraint "ck_producto_precio_pos"
DETAIL:  Failing row contains (1, A.s.cor, Frasco Gotero 24 Ml. 1.000 G., Solución Gotas, 1 g / 100 mL, -5.00, ACTIVO, 10, 23).
```

## E4 Transaccion con ROLLBACK: una venta con su linea se deshace completa

```sql
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:00', 100, 100, 'EFECTIVO') RETURNING id AS venta_nueva \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta_nueva, :p, 2, 50);
SELECT (SELECT count(*) FROM venta WHERE id = :venta_nueva) AS ventas, (SELECT count(*) FROM detalle_venta WHERE venta_id = :venta_nueva) AS lineas;
ROLLBACK;
SELECT (SELECT count(*) FROM venta WHERE id = :venta_nueva) AS ventas_tras_rollback, (SELECT count(*) FROM detalle_venta WHERE venta_id = :venta_nueva) AS lineas_tras_rollback;
```

```
 ventas | lineas 
--------+--------
      1 |      1
(1 row)
 ventas_tras_rollback | lineas_tras_rollback 
----------------------+----------------------
                    0 |                    0
(1 row)
```

## E5 Todo o nada: la segunda linea falla (producto inexistente) y toda la venta debe deshacerse

```sql
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:05', 150, 150, 'TARJETA') RETURNING id AS venta5 \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta5, :p, 1, 50);
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta5, 999999, 1, 100);
ROLLBACK;
SELECT count(*) AS venta_queda_en_la_base FROM venta WHERE id = :venta5;
```

```
ERROR:  insert or update on table "detalle_venta" violates foreign key constraint "fk_dventa_producto"
DETAIL:  Key (producto_id)=(999999) is not present in table "producto".
 venta_queda_en_la_base 
------------------------
                      0
(1 row)
```

## E6 SAVEPOINT: se descarta solo la linea mala y se conserva el resto de la transaccion (aqui se revierte al final para no alterar los datos)

```sql
BEGIN;
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-31 12:10', 50, 50, 'EFECTIVO') RETURNING id AS venta6 \gset
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta6, :p, 1, 50);
SAVEPOINT antes_de_linea_mala;
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (:venta6, 999999, 1, 10);
ROLLBACK TO SAVEPOINT antes_de_linea_mala;
SELECT venta_id, producto_id, cantidad FROM detalle_venta WHERE venta_id = :venta6;
ROLLBACK;
```

```
ERROR:  insert or update on table "detalle_venta" violates foreign key constraint "fk_dventa_producto"
DETAIL:  Key (producto_id)=(999999) is not present in table "producto".
 venta_id | producto_id | cantidad 
----------+-------------+----------
     1006 |           1 |        1
(1 row)
```

## E7 Una operacion de varias tablas: descontar 3 piezas de un lote, y un descuento que dejaria el stock negativo

```sql
BEGIN;
SELECT disponibles AS antes FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
UPDATE lote SET disponibles = disponibles - 3 WHERE producto_id = :lp AND numerolote = :'ln';
SELECT disponibles AS despues FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
UPDATE lote SET disponibles = disponibles - 1000000 WHERE producto_id = :lp AND numerolote = :'ln';
ROLLBACK;
SELECT disponibles AS al_final FROM lote WHERE producto_id = :lp AND numerolote = :'ln';
```

```
 antes 
-------
    80
(1 row)
 despues 
---------
      77
(1 row)
--- intentar vender mas de lo disponible: disponibles quedaria negativo (ck_lote_cantidades)
ERROR:  new row for relation "lote" violates check constraint "ck_lote_cantidades"
DETAIL:  Failing row contains (2, L2604-2-2138, null, 2025-12-24, 2028-02-14, 89, -999923, DISPONIBLE).
 al_final 
----------
       80
(1 row)
```

## Continuación del 2.4 (puntos 1 a 5 del enunciado)

Script: `practica5/sql/edicion-de-valores-parte2.sql`; salida completa: `practica5/evidencias/salida-edicion-parte2.txt`.
Todo va dentro de `BEGIN ... ROLLBACK`, así los datos quedan iguales.

| Caso | Instrucción | Resultado real |
|---|---|---|
| E8 `INSERT ... SELECT` | Copia a una tabla de respaldo los productos de la categoría Analgesia: `INSERT INTO respaldo_producto SELECT * FROM producto WHERE categoria_id = (SELECT id FROM categoria WHERE nombre = 'Analgesia');` | `INSERT 0 32` |
| E9 `UPDATE ... FROM` | Baja 5 % el precio de los productos de un fabricante usando la tabla `fabricante`: `UPDATE producto p SET precioventa = round(p.precioventa * 0.95, 2) FROM fabricante f WHERE f.id = p.fabricante_id AND f.id = :fab;` | `UPDATE 259`; el precio promedio bajó de 284.93 a 270.69 |
| E10 `UPDATE` con `CASE` | Clasifica los lotes: `SET estado = CASE WHEN disponibles = 0 THEN 'AGOTADO' WHEN fechacaducidad < DATE '2026-10-30' THEN 'VENCIDO' ELSE 'DISPONIBLE' END;` | `UPDATE 1055`: 271 AGOTADO y 784 DISPONIBLE (ninguno vencido a esa fecha) |
| E11 `DELETE` con subconsulta | Borra las compras ANULADAS que no tienen lotes: `DELETE FROM compra WHERE estado = 'ANULADA' AND id NOT IN (SELECT compra_id FROM lote WHERE compra_id IS NOT NULL);` | `DELETE 18` (se revirtió) |
| E12 Borrado físico rechazado | `DELETE FROM producto WHERE id = (SELECT producto_id FROM detalle_venta LIMIT 1);` | `ERROR: update or delete on table "producto" violates foreign key constraint "fk_dcompra_producto" on table "detalle_compra"` |
| E13 Borrado lógico | `UPDATE producto SET estado = 'INACTIVO' WHERE id = ... RETURNING id, nombre, estado;` | Atorvastatina quedó `INACTIVO` y sus 12 líneas de venta siguen intactas |

### Borrado lógico o físico: cuándo conviene cada uno

- **Borrado lógico** (`estado = 'INACTIVO'`): cuando la fila tiene historial. Un producto que ya se vendió o compró no puede desaparecer, porque
  las ventas y los lotes lo citan y hay que poder auditarlos. Es lo que hace el sistema con productos, fabricantes y categorías.
  Se puede deshacer cambiando el estado otra vez.
- **Borrado físico** (`DELETE`): cuando la fila no tiene historial o fue un error de captura, por ejemplo una compra ANULADA sin lotes (E11).
  Es definitivo y la base lo bloquea si algo todavía la usa (E12).

### Parte 3 (puntos 1, 4 y 5 del enunciado)

Script: `practica5/sql/edicion-de-valores-parte3.sql`; salida: `practica5/evidencias/salida-edicion-parte3.txt`.

### E14 Insertar cuando el renglón ya existe (`ON CONFLICT`)
Situación: se vuelve a dar de alta un fabricante que ya está registrado (`nombre` es `UNIQUE`).

| Forma | Resultado real |
|---|---|
| `INSERT` normal | `ERROR: duplicate key value violates unique constraint "uq_fabricante_nombre"` |
| `... ON CONFLICT (nombre) DO NOTHING` | `INSERT 0 0`: se ignora el duplicado |
| `... ON CONFLICT (nombre) DO UPDATE SET correo = EXCLUDED.correo` | `INSERT 0 1`: el fabricante existente quedó con el correo nuevo, sin crear otro renglón |

### E15 Venta en tres tablas con punto de recuperación y COMMIT
Situación: un cliente compra dos piezas de un producto y pide otro, pero se arrepiente del segundo.
1. `BEGIN`; se inserta la `venta`, su línea en `detalle_venta` y se descuentan 2 piezas del `lote`.
2. `SAVEPOINT antes_del_segundo_producto` y se agrega la línea del segundo producto.
3. `ROLLBACK TO SAVEPOINT antes_del_segundo_producto` (reversión parcial): solo desaparece la segunda línea. La venta conserva su línea del primer producto.
4. `COMMIT`: ventas pasó de 1000 a 1001 y el stock del lote de 80 a 78. Después se borró la venta de prueba y se restauró el stock para dejar los datos como estaban.

### E16 Transacción que falla a la mitad
Se inserta una venta y su línea (bien) y luego se intenta descontar más stock del que existe. Respuesta del gestor:

```
ERROR:  new row for relation "lote" violates check constraint "ck_lote_cantidades"
DETAIL:  Failing row contains (2, L2604-2-2138, null, 2025-12-24, 2028-02-14, 89, -999920, DISPONIBLE).
ERROR:  current transaction is aborted, commands ignored until end of transaction block
```

Después del error, la transacción queda abortada y se hace `ROLLBACK`. Comprobación:

| | Ventas | Líneas | Stock del lote |
|---|---|---|---|
| Antes | 1000 | 2311 | 80 |
| Después | 1000 | 2311 | 80 |

La venta y su línea, que sí habían entrado bien, también se deshicieron: esa es la diferencia entre "todo o nada" y guardar a medias.

### Qué se pierde al borrar de verdad (considerando las acciones referenciales del 2.2)

| Si se borra… | Qué pasa por la acción referencial | Qué se pierde |
|---|---|---|
| Una `venta` | `CASCADE`: se borran todas sus líneas de `detalle_venta` | El ticket completo y su historial de ventas; los totales del día ya no cuadran. |
| Un `producto` con ventas, compras o lotes | `RESTRICT`: el gestor lo impide (E12) | Nada: la base protege el historial. |
| Un `producto` sin historial (recién capturado por error) | `CASCADE` a `medicamento` u `otro_producto` | Su ficha de subtipo, pero eso es lo esperado. |
| Una `compra` con lotes | `CASCADE` a `detalle_compra`, pero `RESTRICT` de `lote` lo impide | Nada: se protege la trazabilidad del lote. |
| Una `compra` anulada sin lotes | `CASCADE` a sus líneas | Sus líneas, y el registro de que alguna vez se intentó comprar. |

Por eso el borrado lógico es la regla en productos, fabricantes y categorías, y el físico queda para errores de captura o filas sin historial.
