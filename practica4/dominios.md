# Dominios de la farmacia (1.1 y 1.2)

Aquí se explica qué valores acepta cada columna de las 10 tablas y por qué. El esquema original está en
`migraciones/000-esquema.sql`; los cambios de esta práctica están en `migraciones/001-dominios.sql`.
Los nombres de las restricciones son los reales de la base.

## Cambios de la migración 001

| Cambio | Por qué |
|---|---|
| `producto.presentacion`, `producto.contenido`, `medicamento.concentracion` y `medicamento.principioactivo` pasan a `VARCHAR(160)` | Los datos reales no cabían. Antes de migrar, 26 productos se rechazaban por presentación larga (hasta 133 caracteres) y con ellos sus medicamentos y movimientos (ver `pruebas/salida-carga-antes-de-migrar.txt`). |
| Dominio `d_estado` (`ACTIVO` o `INACTIVO`) | La misma regla estaba repetida en `categoria`, `fabricante` y `producto`. Con un dominio se escribe una vez y las tres columnas la comparten. |
| `DEFAULT` en `compra.fecha`, `venta.fechahora` y `venta.metodopago` | El sistema puede llenarlos solo: la fecha de hoy, el momento del ticket y el pago más común. |
| 17 restricciones nuevas (`CHECK` y `UNIQUE`) | Se listan en cada tabla. |

## categoria

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `id` | INT, identidad | No | automático | Llave primaria. |
| `nombre` | VARCHAR(80) | No | — | `uq_categoria_nombre`: no se repite una categoría. |
| `descripcion` | VARCHAR(255) | Sí | — | Texto libre opcional. |
| `estado` | `d_estado` | No | `ACTIVO` | Solo `ACTIVO` o `INACTIVO` (dominio). |

## fabricante

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `id` | INT, identidad | No | automático | Llave primaria. |
| `nombre` | VARCHAR(100) | No | — | `uq_fabricante_nombre`: un laboratorio no se registra dos veces. |
| `correo` | VARCHAR(100) | Sí | — | `uq_fabricante_correo` (no se repite) y `ck_fabricante_correo` (forma `usuario@dominio.ext`). |
| `sitioweb` | VARCHAR(150) | Sí | — | `ck_fabricante_sitioweb`: empieza con `http://` o `https://`. |
| `telefono` | VARCHAR(25) | Sí | — | `ck_fabricante_telefono`: de 7 a 25 caracteres entre dígitos, `+`, `()`, espacio y guion. |
| `pais` | VARCHAR(60) | Sí | — | Texto libre. |
| `estado` | `d_estado` | No | `ACTIVO` | Solo `ACTIVO` o `INACTIVO`. |
| `codigopostal` | VARCHAR(15) | Sí | — | `ck_fabricante_cp`: 5 dígitos. |

## producto

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `id` | INT, identidad | No | automático | Llave primaria. |
| `nombre` | VARCHAR(120) | No | — | `ck_producto_nombre_no_vacio`: no puede ser solo espacios. |
| `presentacion` | VARCHAR(160) | No | — | Obligatoria: sin ella no se distingue la caja de 10 de la de 30. |
| `contenido` | VARCHAR(160) | Sí | — | Concentración o contenido; solo se conoce si el producto cruza con COFEPRIS. |
| `precioventa` | NUMERIC(10,2) | No | — | `ck_producto_precio_pos`: mayor que 0. Se usa `NUMERIC` y no `FLOAT` para no perder centavos. |
| `estado` | `d_estado` | No | `ACTIVO` | Solo `ACTIVO` o `INACTIVO`. |
| `categoria_id` | INT | No | — | Llave foránea a `categoria`. |
| `fabricante_id` | INT | No | — | Llave foránea a `fabricante`. |
| (tabla) | | | | `uq_producto_nombre_pres_fab`: mismo nombre, presentación y fabricante = una sola fila. |

## medicamento (especialización de producto)

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `producto_id` | INT | No | — | Llave primaria y foránea a `producto`. |
| `principioactivo` | VARCHAR(160) | No | — | `ck_medicamento_pa_no_vacio`: todo medicamento declara su principio activo. |
| `concentracion` | VARCHAR(160) | Sí | — | Texto de concentración (viene de COFEPRIS). |
| `requierereceta` | BOOLEAN | No | `FALSE` | Verdadero si la fracción del art. 226 de la Ley General de Salud es I a IV. |

## otro_producto (especialización de producto)

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `producto_id` | INT | No | — | Llave primaria y foránea a `producto`. |
| `tipoproducto` | VARCHAR(60) | No | — | Ejemplo: antiséptico, material de curación. |
| `unidadventa` | VARCHAR(30) | No | — | Ejemplo: caja, botella, bolsa. |

La especialización es disjunta y total (un producto es medicamento **o** otro producto). Eso lo cuida la migración 002.

## compra

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `id` | INT, identidad | No | automático | Llave primaria. |
| `fecha` | DATE | No | `CURRENT_DATE` | `ck_compra_fecha`: no anterior a 2020. |
| `subtotal`, `descuento`, `impuesto`, `total` | NUMERIC(12,2) | No | descuento e impuesto: 0 | `ck_compra_montos`: ninguno negativo. `ck_compra_total`: total = subtotal − descuento + impuesto. `ck_compra_descuento`: descuento ≤ subtotal. |
| `estado` | VARCHAR(15) | No | `PENDIENTE` | `ck_compra_estado`: `PENDIENTE`, `RECIBIDA` o `ANULADA`. |

## detalle_compra

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `compra_id`, `producto_id` | INT | No | — | Llave primaria compuesta; foráneas a `compra` y `producto`. |
| `cantidad` | INT | No | — | `ck_dcompra_cantidad`: mayor que 0. |
| `preciounitario` | NUMERIC(10,2) | No | — | `ck_dcompra_precio`: no negativo. |
| `descuento` | NUMERIC(10,2) | No | 0 | `ck_dcompra_precio` (no negativo) y `ck_dcompra_descuento` (no mayor que cantidad × precio). |

## lote

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `producto_id`, `numerolote` | INT, VARCHAR(40) | No | — | Llave primaria compuesta. `ck_lote_numero`: mayúsculas, dígitos y guion (3 a 40 caracteres). |
| `compra_id` | INT | Sí | — | Vacío = inventario inicial sin compra. Con valor, (compra, producto) debe existir en `detalle_compra`. |
| `fechafabricacion`, `fechacaducidad` | DATE | No | — | `ck_lote_fechas`: caducidad posterior a fabricación. |
| `cantidadrecibida`, `disponibles` | INT | No | — | `ck_lote_cantidades`: recibidas > 0 y 0 ≤ disponibles ≤ recibidas. |
| `estado` | VARCHAR(15) | No | `DISPONIBLE` | `ck_lote_estado`: `DISPONIBLE`, `AGOTADO`, `VENCIDO` o `RETIRADO`. |

## venta

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `id` | INT, identidad | No | automático | Llave primaria. |
| `fechahora` | TIMESTAMP | No | `CURRENT_TIMESTAMP` | Momento del ticket. |
| `subtotal`, `descuento`, `impuesto`, `total` | NUMERIC(12,2) | No | descuento e impuesto: 0 | `ck_venta_montos`, `ck_venta_total` y `ck_venta_descuento` (igual que en compra). |
| `metodopago` | VARCHAR(15) | No | `EFECTIVO` | `ck_venta_pago`: `EFECTIVO`, `TARJETA` o `TRANSFERENCIA`. |
| `estado` | VARCHAR(15) | No | `COMPLETADA` | `ck_venta_estado`: `COMPLETADA` o `ANULADA`. |

## detalle_venta

| Columna | Tipo | ¿Acepta vacío? | Por defecto | Regla |
|---|---|---|---|---|
| `venta_id`, `producto_id` | INT | No | — | Llave primaria compuesta; foráneas a `venta` y `producto`. |
| `cantidad` | INT | No | — | `ck_dventa_cantidad`: mayor que 0. |
| `preciounitario` | NUMERIC(10,2) | No | — | `ck_dventa_precio`: no negativo. |
| `descuento` | NUMERIC(10,2) | No | 0 | `ck_dventa_precio` y `ck_dventa_descuento` (no mayor que cantidad × precio). |

## Restricciones nuevas de la migración 001

`uq_fabricante_nombre`, `ck_fabricante_correo`, `ck_fabricante_telefono`, `ck_fabricante_cp`, `ck_fabricante_sitioweb`,
`ck_producto_nombre_no_vacio`, `ck_producto_precio_pos` (reemplaza a `ck_producto_precio`), `uq_producto_nombre_pres_fab`,
`ck_medicamento_pa_no_vacio`, `ck_compra_total`, `ck_compra_descuento`, `ck_compra_fecha`, `ck_venta_total`,
`ck_venta_descuento`, `ck_dcompra_descuento`, `ck_dventa_descuento` y `ck_lote_numero`: 17 en total, cada una probada en
`pruebas-dominio.md`.
