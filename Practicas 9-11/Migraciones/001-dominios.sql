-- 001-dominios.sql
-- Se aplica sobre esquema.sql. Ajusta tipos al tamano real de los datos (COFEPRIS/PROFECO),
-- agrega un dominio, valores por defecto y restricciones de dominio nuevas.
-- Cada restriccion lleva su regla del negocio.

-- 1. Tipos: los datos reales no caben en los VARCHAR originales (ver pruebas-dominio.md, seccion "antes de migrar")
ALTER TABLE producto    ALTER COLUMN presentacion    TYPE VARCHAR(160); -- PROFECO: hasta 133 caracteres
ALTER TABLE producto    ALTER COLUMN contenido       TYPE VARCHAR(160); -- COFEPRIS: concentracion hasta 152
ALTER TABLE medicamento ALTER COLUMN concentracion   TYPE VARCHAR(160);
ALTER TABLE medicamento ALTER COLUMN principioactivo TYPE VARCHAR(160); -- COFEPRIS: hasta 129

-- 2. Dominio: el estado ACTIVO/INACTIVO se repetia en tres tablas con la misma regla
CREATE DOMAIN d_estado AS VARCHAR(10)
  CONSTRAINT ck_d_estado CHECK (VALUE IN ('ACTIVO', 'INACTIVO'));

ALTER TABLE categoria  DROP CONSTRAINT ck_categoria_estado;
ALTER TABLE fabricante DROP CONSTRAINT ck_fabricante_estado;
ALTER TABLE producto   DROP CONSTRAINT ck_producto_estado;

ALTER TABLE categoria  ALTER COLUMN estado DROP DEFAULT, ALTER COLUMN estado TYPE d_estado, ALTER COLUMN estado SET DEFAULT 'ACTIVO';
ALTER TABLE fabricante ALTER COLUMN estado DROP DEFAULT, ALTER COLUMN estado TYPE d_estado, ALTER COLUMN estado SET DEFAULT 'ACTIVO';
ALTER TABLE producto   ALTER COLUMN estado DROP DEFAULT, ALTER COLUMN estado TYPE d_estado, ALTER COLUMN estado SET DEFAULT 'ACTIVO';

-- 3. DEFAULT: valores que el sistema puede llenar solo
ALTER TABLE compra ALTER COLUMN fecha      SET DEFAULT CURRENT_DATE;      -- una compra captura su fecha del dia
ALTER TABLE venta  ALTER COLUMN fechahora  SET DEFAULT CURRENT_TIMESTAMP; -- un ticket se registra al momento
ALTER TABLE venta  ALTER COLUMN metodopago SET DEFAULT 'EFECTIVO';        -- el pago mas comun en mostrador

-- 4. CHECK y UNIQUE nuevos (una regla de negocio cada uno)
-- fabricante
ALTER TABLE fabricante ADD CONSTRAINT uq_fabricante_nombre  UNIQUE (nombre);                                   -- un laboratorio no se registra dos veces
ALTER TABLE fabricante ADD CONSTRAINT ck_fabricante_correo  CHECK (correo ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'); -- correo con forma usuario@dominio.ext
ALTER TABLE fabricante ADD CONSTRAINT ck_fabricante_telefono CHECK (telefono ~ '^[0-9+() -]{7,25}$');          -- solo digitos y signos telefonicos
ALTER TABLE fabricante ADD CONSTRAINT ck_fabricante_cp       CHECK (codigopostal ~ '^[0-9]{5}$');              -- codigo postal mexicano de 5 digitos
ALTER TABLE fabricante ADD CONSTRAINT ck_fabricante_sitioweb CHECK (sitioweb ~ '^https?://');                  -- direccion web completa
-- producto
ALTER TABLE producto ADD CONSTRAINT ck_producto_nombre_no_vacio CHECK (length(btrim(nombre)) > 0);             -- un nombre de espacios no identifica nada
ALTER TABLE producto DROP CONSTRAINT ck_producto_precio;
ALTER TABLE producto ADD CONSTRAINT ck_producto_precio_pos CHECK (precioventa > 0);                            -- un producto a la venta no cuesta cero
ALTER TABLE producto ADD CONSTRAINT uq_producto_nombre_pres_fab UNIQUE (nombre, presentacion, fabricante_id);  -- mismo producto y presentacion del mismo fabricante = una sola fila
ALTER TABLE medicamento ADD CONSTRAINT ck_medicamento_pa_no_vacio CHECK (length(btrim(principioactivo)) > 0);  -- todo medicamento declara su principio activo
-- compra y venta: los totales deben cuadrar
ALTER TABLE compra ADD CONSTRAINT ck_compra_total     CHECK (total = subtotal - descuento + impuesto);
ALTER TABLE compra ADD CONSTRAINT ck_compra_descuento CHECK (descuento <= subtotal);                           -- no se descuenta mas de lo comprado
ALTER TABLE compra ADD CONSTRAINT ck_compra_fecha     CHECK (fecha >= DATE '2020-01-01');                      -- la farmacia no tiene compras anteriores a 2020
ALTER TABLE venta  ADD CONSTRAINT ck_venta_total      CHECK (total = subtotal - descuento + impuesto);
ALTER TABLE venta  ADD CONSTRAINT ck_venta_descuento  CHECK (descuento <= subtotal);
-- detalles
ALTER TABLE detalle_compra ADD CONSTRAINT ck_dcompra_descuento CHECK (descuento <= cantidad * preciounitario);
ALTER TABLE detalle_venta  ADD CONSTRAINT ck_dventa_descuento  CHECK (descuento <= cantidad * preciounitario);
-- lote
ALTER TABLE lote ADD CONSTRAINT ck_lote_numero CHECK (numerolote ~ '^[A-Z0-9][A-Z0-9-]{2,39}$');              -- numero de lote en mayusculas, digitos y guion
