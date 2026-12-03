# 4.3 · Operaciones de farmacia

```sql
CALL vender(140,'L2603-140-3775',2);
CALL vender(140,'L2603-140-3775',999);
CALL cambiar_precio(140,12);
CALL cambiar_precio(140,-1);
```

vender valida cantidad y producto, descuenta de un lote elegible mediante UPDATE condicionado por saldo y registra cabecera y detalle con el precio vigente. La condición en UPDATE protege el inventario ante ventas concurrentes. cambiar_precio valida rango, decimales y existencia. El registro de auditoría se genera con el cambio. Una excepción revierte el trabajo de la llamada. Las pruebas capturan sólo los códigos previstos para poder continuar, y abortan si el gestor acepta una operación que debía rechazar.

## Controles esperados de la prueba

El producto 140 tiene dos lotes de 39 y 30 unidades. Para mantener reproducible el ensayo se garantiza una vigencia mínima de treinta días al primer lote dentro de la transacción. La venta de dos unidades a 622.50 suma 1245.00. Después se cambia el precio a 12.00 para comprobar la auditoría.

|Etapa|Ventas|Detalles|Unidades totales|Eventos|Precio|
|---|---:|---:|---:|---:|---:|
|Inicial|1000|2311|69|0|622.50|
|Dos llamadas válidas|1001|2312|67|1|12.00|
|Tras rechazar 999 unidades y precio negativo|1001|2312|67|1|12.00|

La salida de PostgreSQL se guarda en evidencias/farmacia.txt. ROLLBACK revierte las filas de prueba. Las secuencias pueden avanzar.

## 4.4 · Actualización de la matriz de permisos de la práctica 4

La migración reproduce el permiso inicial en la copia de laboratorio y aplica este cambio al rol de aplicación. El propietario conserva el control de los objetos.

|Objeto|Aplicación al inicio|Aplicación al final|
|---|---|---|
|venta, detalle_venta, producto y lote|INSERT, UPDATE, DELETE|SELECT|
|existencias|Sin concesión|SELECT|
|bitacora|Sin concesión|Sin concesión|
|vender y cambiar_precio|Por crear|EXECUTE|

La matriz previa permitía escritura directa a la aplicación. La migración 005 retira INSERT, UPDATE y DELETE y revoca EXECUTE de PUBLIC. SECURITY DEFINER ejecuta con los privilegios del propietario y una ruta de esquemas controlada. SET LOCAL ROLE comprueba que la aplicación recibe denegación al actualizar producto e insertar venta directamente y puede ejecutar ambos procedimientos.




### migraciones/005-procedimientos.sql

~~~sql
DO $$
BEGIN
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='rol_app_farmacia') THEN
   CREATE ROLE rol_app_farmacia NOLOGIN;
 END IF;
END $$;
GRANT USAGE ON SCHEMA public TO rol_app_farmacia;
GRANT INSERT, UPDATE, DELETE ON venta, detalle_venta, producto, lote TO rol_app_farmacia;
CREATE PROCEDURE vender(p_id int,p_lote text,p_unidades int)
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
DECLARE precio numeric; folio int;
BEGIN
 IF coalesce(p_unidades,0)<=0 THEN RAISE EXCEPTION 'Cantidad inválida' USING ERRCODE='P9002'; END IF;
 SELECT precioventa INTO precio FROM public.producto WHERE id=p_id AND estado='ACTIVO' FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Producto inexistente o inactivo' USING ERRCODE='P9002'; END IF;
 UPDATE public.lote SET disponibles=disponibles-p_unidades,estado=CASE WHEN disponibles=p_unidades THEN 'AGOTADO' ELSE estado END
 WHERE producto_id=p_id AND numerolote=p_lote AND estado='DISPONIBLE' AND fechacaducidad>CURRENT_DATE AND disponibles>=p_unidades;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lote no disponible, vencido o con saldo insuficiente' USING ERRCODE='P9002'; END IF;
 INSERT INTO public.venta(fechahora,subtotal,total,metodopago) VALUES(localtimestamp,precio*p_unidades,precio*p_unidades,'EFECTIVO') RETURNING id INTO folio;
 INSERT INTO public.detalle_venta(venta_id,producto_id,cantidad,preciounitario) VALUES(folio,p_id,p_unidades,precio);
END $$;
CREATE PROCEDURE cambiar_precio(p_id int,p_precio numeric)
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,pg_temp AS $$
BEGIN
 IF p_precio IS NULL OR p_precio<=0 OR p_precio>99999999.99 OR p_precio<>round(p_precio,2) THEN RAISE EXCEPTION 'Precio fuera de rango' USING ERRCODE='P9003'; END IF;
 UPDATE public.producto SET precioventa=p_precio WHERE id=p_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Producto inexistente' USING ERRCODE='P9003'; END IF;
END $$;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON PROCEDURE vender(int,text,int), cambiar_precio(int,numeric) FROM PUBLIC;
GRANT SELECT ON venta,detalle_venta,producto,lote,existencias TO rol_app_farmacia;
REVOKE INSERT,UPDATE,DELETE ON venta,detalle_venta,producto,lote FROM rol_app_farmacia;
GRANT EXECUTE ON PROCEDURE vender(int,text,int), cambiar_precio(int,numeric) TO rol_app_farmacia;

~~~


### pruebas/farmacia.sql

~~~sql
BEGIN;
DO $$ BEGIN
 UPDATE producto SET estado='INACTIVO' WHERE id=2;
 BEGIN INSERT INTO detalle_venta VALUES(1,2,1,20,0); RAISE EXCEPTION 'Aceptó inactivo';
 EXCEPTION WHEN SQLSTATE 'P9001' THEN RAISE NOTICE '%',SQLERRM; END;
 INSERT INTO detalle_venta VALUES(1,3,1,30,0);
 UPDATE producto SET precioventa=precioventa WHERE id=140;
 IF EXISTS(TABLE bitacora) THEN RAISE EXCEPTION 'Auditoría falsa'; END IF;
 UPDATE producto SET precioventa=623.50 WHERE id=140;
 IF (SELECT count(*) FROM bitacora WHERE anterior=622.50 AND nuevo=623.50)<>1 THEN RAISE EXCEPTION 'Auditoría incorrecta'; END IF;
 UPDATE lote SET estado=estado WHERE producto_id=140;
 IF (SELECT unidades FROM existencias WHERE producto_id=140) IS DISTINCT FROM 69 THEN RAISE EXCEPTION 'Cambio espurio'; END IF;
 UPDATE lote SET disponibles=38 WHERE numerolote='L2603-140-3775' AND producto_id=140;
 IF (SELECT unidades FROM existencias WHERE producto_id=140) IS DISTINCT FROM 68 THEN RAISE EXCEPTION 'Stock incorrecto'; END IF;
 RAISE NOTICE 'BEFORE, auditoría y stock correctos';
END $$;
TABLE bitacora;
ROLLBACK;
BEGIN;
UPDATE lote SET fechacaducidad=GREATEST(fechacaducidad,current_date+30) WHERE producto_id=140 AND numerolote='L2603-140-3775';
SELECT (SELECT unidades FROM existencias WHERE producto_id=140) AS stock, (SELECT precioventa FROM producto WHERE id=140) AS precio, count(*) AS ventas_antes,(SELECT count(*) FROM detalle_venta) AS lineas_antes,(SELECT count(*) FROM bitacora) AS eventos_antes FROM venta;
SET LOCAL ROLE rol_app_farmacia;
DO $$ BEGIN
 BEGIN UPDATE producto SET precioventa=1 WHERE id=140; RAISE EXCEPTION 'Escritura directa autorizada';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'UPDATE directo rechazado'; END;
 BEGIN INSERT INTO venta(fechahora,subtotal,total,metodopago) VALUES(now(),1,1,'EFECTIVO'); RAISE EXCEPTION 'INSERT autorizado';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'INSERT directo rechazado'; END;
END $$;
CALL vender(140,'L2603-140-3775',2);
CALL cambiar_precio(140,12);
RESET ROLE;
SELECT (SELECT unidades FROM existencias WHERE producto_id=140) AS stock, (SELECT precioventa FROM producto WHERE id=140) AS precio, count(*) AS ventas_ok,(SELECT count(*) FROM detalle_venta) AS lineas_ok,(SELECT count(*) FROM bitacora) AS eventos_ok FROM venta;
SET LOCAL ROLE rol_app_farmacia;
DO $$ BEGIN
 BEGIN CALL vender(140,'L2603-140-3775',999); RAISE EXCEPTION 'Sobreventa aceptada'; EXCEPTION WHEN SQLSTATE 'P9002' THEN RAISE NOTICE '%',SQLERRM; END;
 BEGIN CALL cambiar_precio(140,-1); RAISE EXCEPTION 'Precio inválido aceptado'; EXCEPTION WHEN SQLSTATE 'P9003' THEN RAISE NOTICE '%',SQLERRM; END;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF (SELECT count(*) FROM venta)<>1001 OR (SELECT count(*) FROM detalle_venta)<>2312 OR (SELECT count(*) FROM bitacora)<>1 OR (SELECT unidades FROM existencias WHERE producto_id=140) IS DISTINCT FROM 67 OR (SELECT precioventa FROM producto WHERE id=140)<>12 THEN RAISE EXCEPTION 'Estado incorrecto tras pruebas'; END IF;
END $$;
SELECT (SELECT unidades FROM existencias WHERE producto_id=140) AS stock, (SELECT precioventa FROM producto WHERE id=140) AS precio, count(*) AS ventas_final,(SELECT count(*) FROM detalle_venta) AS lineas_final,(SELECT count(*) FROM bitacora) AS eventos_final FROM venta;
ROLLBACK;

~~~
