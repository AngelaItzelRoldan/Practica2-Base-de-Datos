# Pruebas referenciales (2.3)

Cada llave foránea se prueba con un caso que el gestor rechaza y otro que permite. Los mensajes son los reales de PostgreSQL 16
(script `practica5/sql/pruebas-referenciales.sql`, salida completa en `practica5/evidencias/salida-pruebas-referenciales.txt`).
Los casos que cambian datos van dentro de `BEGIN ... ROLLBACK`, así la base poblada queda igual.
Los nombres como `:cat` o `:v` son variables de psql que guardan ids reales de la base (se llenan con `\gset` al inicio del script).

## R1 INSERT hijo sin padre: detalle_venta con venta inexistente (fk_dventa_venta)

```sql
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario) VALUES (999999, 1, 1, 10);
```

```
ERROR:  insert or update on table "detalle_venta" violates foreign key constraint "fk_dventa_venta"
DETAIL:  Key (venta_id)=(999999) is not present in table "venta".
```

## R2 INSERT hijo sin padre: producto con categoria inexistente (fk_producto_categoria)

```sql
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba R2', 'Caja', 10, 999, 1);
```

```
ERROR:  insert or update on table "producto" violates foreign key constraint "fk_producto_categoria"
DETAIL:  Key (categoria_id)=(999) is not present in table "categoria".
```

## R3 DELETE padre con hijos (RESTRICT): borrar una categoria con productos

```sql
DELETE FROM categoria WHERE id = :cat;
```

```
ERROR:  update or delete on table "categoria" violates foreign key constraint "fk_producto_categoria" on table "producto"
DETAIL:  Key (id)=(1) is still referenced from table "producto".
```

## R4 DELETE padre con hijos (RESTRICT): borrar un fabricante con productos

```sql
DELETE FROM fabricante WHERE id = :fab;
```

```
ERROR:  update or delete on table "fabricante" violates foreign key constraint "fk_producto_fabricante" on table "producto"
DETAIL:  Key (id)=(1) is still referenced from table "producto".
```

## R5 DELETE padre con historial (RESTRICT): borrar un producto con lotes y ventas

```sql
DELETE FROM producto WHERE id = :pl;
```

```
ERROR:  update or delete on table "producto" violates foreign key constraint "fk_dcompra_producto" on table "detalle_compra"
DETAIL:  Key (id)=(140) is still referenced from table "detalle_compra".
```

## R6 DELETE en CASCADE: borrar una venta borra sus lineas

```sql
BEGIN;
SELECT (SELECT count(*) FROM detalle_venta WHERE venta_id = :v) AS lineas_antes;
DELETE FROM venta WHERE id = :v;
SELECT (SELECT count(*) FROM detalle_venta WHERE venta_id = :v) AS lineas_despues;
ROLLBACK;
```

```
 lineas_antes 
--------------
            3
(1 row)
 lineas_despues 
----------------
              0
(1 row)
```

## R7 UPDATE en CASCADE: cambiar el id de una categoria actualiza sus productos

```sql
BEGIN;
SELECT count(*) AS productos_con_categoria_antes FROM producto WHERE categoria_id = :cat;
UPDATE categoria SET id = 5000 WHERE id = :cat;
SELECT count(*) AS productos_con_categoria_5000 FROM producto WHERE categoria_id = 5000;
ROLLBACK;
```

```
 productos_con_categoria_antes 
-------------------------------
                            32
(1 row)
 productos_con_categoria_5000 
------------------------------
                           32
(1 row)
```

## R8 Borrar una compra que ya origino lotes: CASCADE a detalle_compra, pero RESTRICT de lote lo impide

```sql
DELETE FROM compra WHERE id = :c;
```

```
ERROR:  update or delete on table "detalle_compra" violates foreign key constraint "fk_lote_dcompra" on table "lote"
DETAIL:  Key (compra_id, producto_id)=(1, 140) is still referenced from table "lote".
```

## R9 Llave compuesta: lote que cita una compra en la que ese producto no esta (fk_lote_dcompra)

```sql
INSERT INTO lote (producto_id, numerolote, compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (:pl, 'LOTE-R9', :c2, '2026-01-01', '2027-01-01', 5, 5);
```

```
ERROR:  insert or update on table "lote" violates foreign key constraint "fk_lote_dcompra"
DETAIL:  Key (compra_id, producto_id)=(2, 140) is not present in table "detalle_compra".
```

## R10 Llave compuesta con NULL: lote sin compra (inventario inicial) SI se permite

```sql
BEGIN;
INSERT INTO lote (producto_id, numerolote, compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (:pl, 'LOTE-R10', NULL, '2026-01-01', '2027-01-01', 5, 5) RETURNING producto_id, numerolote, compra_id;
ROLLBACK;
```

```
 producto_id | numerolote | compra_id 
-------------+------------+-----------
         140 | LOTE-R10   |          
(1 row)
```

## R11 Especializacion disjunta: un otro_producto no puede ser tambien medicamento

```sql
INSERT INTO medicamento (producto_id, principioactivo) SELECT producto_id, 'Prueba' FROM otro_producto LIMIT 1;
```

```
ERROR:  El producto 13 ya es otro_producto; no puede ser medicamento
CONTEXT:  PL/pgSQL function fn_producto_disjunto() line 4 at RAISE
```

## R12 Especializacion total: producto sin subtipo se rechaza al COMMIT (restriccion diferida)

```sql
BEGIN;
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba R12', 'Caja', 10, 1, 1);
COMMIT;
```

```
ERROR:  El producto 496 no es medicamento ni otro_producto
CONTEXT:  PL/pgSQL function fn_producto_total() line 8 at RAISE
```

## R13 Especializacion total cumplida: producto y medicamento en la misma transaccion SI pasa; luego DELETE producto -> CASCADE a medicamento

```sql
BEGIN;
INSERT INTO producto (id, nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES (900001, 'Prueba R13', 'Caja', 10, 1, 1);
INSERT INTO medicamento (producto_id, principioactivo) VALUES (900001, 'Prueba');
SELECT count(*) AS medicamentos_antes FROM medicamento WHERE producto_id = 900001;
DELETE FROM producto WHERE id = 900001;
SELECT count(*) AS medicamentos_despues FROM medicamento WHERE producto_id = 900001;
COMMIT;
```

```
 medicamentos_antes 
--------------------
                  1
(1 row)
 medicamentos_despues 
----------------------
                    0
(1 row)
```
