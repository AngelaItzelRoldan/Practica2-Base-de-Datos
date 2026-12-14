# Pruebas de restricciones de dominio (1.5)

Cada caso es un `INSERT` que intenta romper una regla. Los mensajes son los que devolvió PostgreSQL 16 al ejecutar
`practica4/pruebas/pruebas-dominio.sql` sobre la base ya poblada (salida completa en `practica4/pruebas/salida-pruebas-dominio.txt`).

## P1 NOT NULL: producto sin nombre

**Regla del negocio:** Todo producto tiene nombre.

**Instrucción:**
```sql
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES (NULL, 'Caja con 10 Tabletas', 30, 1, 1);
```

**Respuesta del gestor:**
```
ERROR:  null value in column "nombre" of relation "producto" violates not-null constraint
DETAIL:  Failing row contains (491, null, Caja con 10 Tabletas, null, 30.00, ACTIVO, 1, 1).
```

## P2 CHECK: nombre de solo espacios (ck_producto_nombre_no_vacio)

**Regla del negocio:** Un nombre hecho de espacios no identifica nada.

**Instrucción:**
```sql
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('   ', 'Caja con 10 Tabletas', 30, 1, 1);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "producto" violates check constraint "ck_producto_nombre_no_vacio"
DETAIL:  Failing row contains (492,    , Caja con 10 Tabletas, null, 30.00, ACTIVO, 1, 1).
```

## P3 CHECK: precio cero (ck_producto_precio_pos)

**Regla del negocio:** Un producto a la venta no puede costar cero.

**Instrucción:**
```sql
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id) VALUES ('Prueba P3', 'Caja', 0, 1, 1);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "producto" violates check constraint "ck_producto_precio_pos"
DETAIL:  Failing row contains (493, Prueba P3, Caja, null, 0.00, ACTIVO, 1, 1).
```

## P4 UNIQUE: fabricante con nombre repetido (uq_fabricante_nombre)

**Regla del negocio:** Un laboratorio no se registra dos veces.

**Instrucción:**
```sql
INSERT INTO fabricante (nombre) SELECT nombre FROM fabricante WHERE id = 2;
```

**Respuesta del gestor:**
```
ERROR:  duplicate key value violates unique constraint "uq_fabricante_nombre"
DETAIL:  Key (nombre)=(ABBOTT LABORATORIES DE MÉXICO, S.A. DE C.V.) already exists.
```

## P5 UNIQUE compuesta: mismo producto, presentacion y fabricante (uq_producto_nombre_pres_fab)

**Regla del negocio:** El mismo producto, con la misma presentación y del mismo fabricante, es una sola fila.

**Instrucción:**
```sql
INSERT INTO producto (nombre, presentacion, precioventa, categoria_id, fabricante_id)
SELECT nombre, presentacion, precioventa, categoria_id, fabricante_id FROM producto WHERE id = 1;
```

**Respuesta del gestor:**
```
ERROR:  duplicate key value violates unique constraint "uq_producto_nombre_pres_fab"
DETAIL:  Key (nombre, presentacion, fabricante_id)=(A.s.cor, Frasco Gotero 24 Ml. 1.000 G., Solución Gotas, 23) already exists.
```

## P6 CHECK de formato: correo sin arroba (ck_fabricante_correo)

**Regla del negocio:** El correo debe tener forma usuario@dominio.ext.

**Instrucción:**
```sql
INSERT INTO fabricante (nombre, correo) VALUES ('Lab Prueba P6', 'contacto.labprueba.com');
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "fabricante" violates check constraint "ck_fabricante_correo"
DETAIL:  Failing row contains (63, Lab Prueba P6, contacto.labprueba.com, null, null, null, ACTIVO, null).
```

## P7 CHECK de formato: telefono con letras (ck_fabricante_telefono)

**Regla del negocio:** El teléfono solo lleva dígitos y signos de teléfono.

**Instrucción:**
```sql
INSERT INTO fabricante (nombre, telefono) VALUES ('Lab Prueba P7', '55-ABCD-1234');
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "fabricante" violates check constraint "ck_fabricante_telefono"
DETAIL:  Failing row contains (64, Lab Prueba P7, null, null, 55-ABCD-1234, null, ACTIVO, null).
```

## P8 CHECK de formato: codigo postal de 4 digitos (ck_fabricante_cp)

**Regla del negocio:** El código postal mexicano tiene 5 dígitos.

**Instrucción:**
```sql
INSERT INTO fabricante (nombre, codigopostal) VALUES ('Lab Prueba P8', '1460');
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "fabricante" violates check constraint "ck_fabricante_cp"
DETAIL:  Failing row contains (65, Lab Prueba P8, null, null, null, null, ACTIVO, 1460).
```

## P9 DOMINIO: estado fuera de ACTIVO/INACTIVO (d_estado)

**Regla del negocio:** Una categoría solo puede estar ACTIVO o INACTIVO (dominio d_estado).

**Instrucción:**
```sql
INSERT INTO categoria (nombre, estado) VALUES ('Categoria P9', 'EN_ESPERA');
```

**Respuesta del gestor:**
```
ERROR:  value for domain d_estado violates check constraint "ck_d_estado"
```

## P10 CHECK entre columnas: caducidad no posterior a fabricacion (ck_lote_fechas)

**Regla del negocio:** Un lote no puede caducar antes (o el mismo día) de su fabricación.

**Instrucción:**
```sql
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'LOTE-P10', '2026-06-01', '2026-05-01', 10, 10);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "lote" violates check constraint "ck_lote_fechas"
DETAIL:  Failing row contains (1, LOTE-P10, null, 2026-06-01, 2026-05-01, 10, 10, DISPONIBLE).
```

## P11 CHECK entre columnas: disponibles mayores a lo recibido (ck_lote_cantidades)

**Regla del negocio:** No pueden quedar más piezas disponibles que las recibidas.

**Instrucción:**
```sql
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'LOTE-P11', '2026-01-01', '2027-01-01', 10, 11);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "lote" violates check constraint "ck_lote_cantidades"
DETAIL:  Failing row contains (1, LOTE-P11, null, 2026-01-01, 2027-01-01, 10, 11, DISPONIBLE).
```

## P12 CHECK de formato: numero de lote en minusculas (ck_lote_numero)

**Regla del negocio:** El número de lote va en mayúsculas, dígitos y guion.

**Instrucción:**
```sql
INSERT INTO lote (producto_id, numerolote, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles)
VALUES (1, 'lote p12', '2026-01-01', '2027-01-01', 10, 10);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "lote" violates check constraint "ck_lote_numero"
DETAIL:  Failing row contains (1, lote p12, null, 2026-01-01, 2027-01-01, 10, 10, DISPONIBLE).
```

## P13 CHECK aritmetico: total que no cuadra (ck_venta_total)

**Regla del negocio:** El total de una venta es subtotal − descuento + impuesto.

**Instrucción:**
```sql
INSERT INTO venta (fechahora, subtotal, descuento, impuesto, total, metodopago) VALUES ('2026-10-20 10:00', 100, 10, 0, 100, 'EFECTIVO');
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "venta" violates check constraint "ck_venta_total"
DETAIL:  Failing row contains (1001, 2026-10-20 10:00:00, 100.00, 10.00, 0.00, 100.00, EFECTIVO, COMPLETADA).
```

## P14 CHECK de lista: metodo de pago no permitido (ck_venta_pago)

**Regla del negocio:** La caja solo acepta EFECTIVO, TARJETA o TRANSFERENCIA.

**Instrucción:**
```sql
INSERT INTO venta (fechahora, subtotal, total, metodopago) VALUES ('2026-10-20 10:00', 100, 100, 'BITCOIN');
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "venta" violates check constraint "ck_venta_pago"
DETAIL:  Failing row contains (1002, 2026-10-20 10:00:00, 100.00, 0.00, 0.00, 100.00, BITCOIN, COMPLETADA).
```

## P15 CHECK entre columnas: descuento mayor al importe de la linea (ck_dventa_descuento)

**Regla del negocio:** El descuento de una línea no puede ser mayor que su importe.

**Instrucción:**
```sql
INSERT INTO detalle_venta (venta_id, producto_id, cantidad, preciounitario, descuento) VALUES (1, 999999, 1, 50, 60);
```

**Respuesta del gestor:**
```
ERROR:  new row for relation "detalle_venta" violates check constraint "ck_dventa_descuento"
DETAIL:  Failing row contains (1, 999999, 1, 50.00, 60.00).
```

## P16 TIPO: texto mas largo que la columna (codigopostal VARCHAR(15))

**Regla del negocio:** Un texto más largo que la columna se rechaza.

**Instrucción:**
```sql
INSERT INTO fabricante (nombre, codigopostal) VALUES ('Lab Prueba P16', '12345678901234567890');
```

**Respuesta del gestor:**
```
ERROR:  value too long for type character varying(15)
```

## P17 TIPO: fecha invalida

**Regla del negocio:** Una fecha inexistente se rechaza.

**Instrucción:**
```sql
INSERT INTO compra (fecha, subtotal, total) VALUES ('2026-13-45', 100, 100);
```

**Respuesta del gestor:**
```
ERROR:  date/time field value out of range: "2026-13-45"
LINE 1: ...SERT INTO compra (fecha, subtotal, total) VALUES ('2026-13-4...
                                                             ^
HINT:  Perhaps you need a different "datestyle" setting.
```

## DEFAULT: venta sin fechahora, metodopago ni estado (deben llenarse solos)

**Instrucción:**
```sql
BEGIN;
INSERT INTO venta (subtotal, total) VALUES (100, 100) RETURNING id, fechahora IS NOT NULL AS tiene_fecha, metodopago, estado;
ROLLBACK;
```

**Respuesta del gestor:**
```
  id  | tiene_fecha | metodopago |   estado   
------+-------------+------------+------------
 1003 | t           | EFECTIVO   | COMPLETADA
(1 row)
```
