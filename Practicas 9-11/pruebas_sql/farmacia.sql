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
