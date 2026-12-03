# 4.1 · Universidad avanzada

La cifra oficial se usa en la consulta 36. Después, en la copia de trabajo, 006-universidad.sql cuenta todas las inscripciones por grupo, incluidos los grupos vacíos. Un disparador AFTER por fila resta al grupo OLD al borrar, suma a NEW al insertar y hace ambas operaciones cuando hay traslado. Un CHECK local no puede contar otras filas. UNIQUE y FK sólo resuelven identidad y referencias.

La vista diferencias señala todo grupo cuyo contador difiere de COUNT(id_inscripcion). Se comprueba al inicio, después de una inscripción temporal, de trasladarla, darla de baja y eliminar a 2022-001. En los datos revisados esta matrícula tiene tres inscripciones, en los grupos 7, 8 y 17. El borrado en cascada de PostgreSQL debe activar el disparador de cada fila eliminada. La prueba exige que queden cero inscripciones de la matrícula y cero grupos descuadrados. Todo se revierte para conservar la copia. Ver pruebas/universidad.sql y evidencias/universidad.txt.

## 4.2 · Farmacontrol

|Disparador por fila|Regla y necesidad|Caso de actuación y control|Efecto de 100 000 filas|
|---|---|---|---|
|venta_activa, BEFORE|Una FK admite un producto existente pero inactivo. Se consulta su estado antes de agregar la línea.|El producto 2 desactivado debe fallar. El 3 activo se inserta.|Hasta 100 000 consultas por PK y bloqueos compartidos. Una operación rechazada revierte la sentencia.|
|auditar, AFTER|Una restricción no registra autor, instante ni valores anterior y nuevo.|Cambiar 622.50 por 623.50 en el producto 140 genera un evento. Asignar el mismo precio genera cero.|Hasta 100 000 escrituras y crecimiento del registro de transacciones.|
|stock, AFTER|La suma de lotes vive en varias filas. Se conserva para consultar disponibilidad en caja por clave sin agrupar todos los lotes.|Pasar de 39 a 38 en el lote L2603-140-3775 reduce el total de 69 a 68. Modificar sólo estado lo deja igual.|Se acumulan escrituras sobre las mismas claves. Para grandes importaciones convendría agrupar deltas por producto en una transición por sentencia.|

El stock suma unidades físicas disponibles según el campo disponibles. El procedimiento comprueba también estado y caducidad al vender. Las pruebas son transaccionales y fallan al incumplirse una condición. Ver migraciones/004-reglas.sql y pruebas/farmacia.sql.




### migraciones/006-universidad.sql

~~~sql
UPDATE grupos g SET inscritos=(SELECT count(*) FROM inscripciones i WHERE i.id_grupo=g.id_grupo);
CREATE FUNCTION ajustar_grupo() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP <> 'INSERT' THEN UPDATE grupos SET inscritos=inscritos-1 WHERE id_grupo=OLD.id_grupo; END IF;
 IF TG_OP <> 'DELETE' THEN UPDATE grupos SET inscritos=inscritos+1 WHERE id_grupo=NEW.id_grupo; END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER mantener_inscritos AFTER INSERT OR DELETE OR UPDATE OF id_grupo ON inscripciones FOR EACH ROW EXECUTE FUNCTION ajustar_grupo();
CREATE VIEW diferencias AS SELECT g.id_grupo,g.inscritos,count(i.id_inscripcion) AS reales FROM grupos g LEFT JOIN inscripciones i USING(id_grupo) GROUP BY g.id_grupo,g.inscritos HAVING g.inscritos IS DISTINCT FROM count(i.id_inscripcion);
CREATE FUNCTION comprobar_grupos(etapa text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 IF EXISTS(TABLE diferencias) THEN RAISE EXCEPTION 'Descuadre en %',etapa; END IF;
 RAISE NOTICE '%: 0 grupos descuadrados',etapa;
END $$;

~~~


### pruebas/universidad.sql

~~~sql
BEGIN;
SELECT comprobar_grupos('recuento inicial');
DO $$ DECLARE g1 int; g2 int; folio int; n int;
BEGIN
 SELECT min(id_grupo),max(id_grupo) INTO g1,g2 FROM grupos g WHERE NOT EXISTS (SELECT 1 FROM inscripciones i WHERE i.id_grupo=g.id_grupo AND matricula_estudiante='2022-001');
 IF g1 IS NULL OR g1=g2 THEN RAISE EXCEPTION 'Faltan grupos libres'; END IF;
 INSERT INTO inscripciones(matricula_estudiante,id_grupo,fecha_inscripcion) VALUES('2022-001',g1,current_date) RETURNING id_inscripcion INTO folio;
 PERFORM comprobar_grupos('alta');
 UPDATE inscripciones SET id_grupo=g2 WHERE id_inscripcion=folio;
 PERFORM comprobar_grupos('cambio');
 DELETE FROM inscripciones WHERE id_inscripcion=folio;
 PERFORM comprobar_grupos('baja');
 SELECT count(*) INTO n FROM inscripciones WHERE matricula_estudiante='2022-001';
 DELETE FROM estudiantes WHERE matricula='2022-001';
 IF NOT FOUND OR n=0 OR EXISTS(SELECT FROM inscripciones WHERE matricula_estudiante='2022-001') THEN RAISE EXCEPTION 'Cascada incompleta'; END IF;
 RAISE NOTICE 'Baja 2022-001: % inscripciones antes, 0 después',n;
 PERFORM comprobar_grupos('borrado en cascada');
END $$;
TABLE diferencias;
ROLLBACK;

~~~


### migraciones/004-reglas.sql

~~~sql
CREATE TABLE bitacora(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, actor text, momento timestamptz, producto_id int, anterior numeric, nuevo numeric);
CREATE TABLE existencias(producto_id int PRIMARY KEY REFERENCES producto ON DELETE CASCADE, unidades bigint NOT NULL);
INSERT INTO existencias SELECT producto_id,sum(disponibles) FROM lote GROUP BY producto_id;
CREATE FUNCTION validar_venta() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 PERFORM 1 FROM producto WHERE id=NEW.producto_id AND estado='ACTIVO' FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'El producto % no está activo',NEW.producto_id USING ERRCODE='P9001'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER venta_activa BEFORE INSERT OR UPDATE OF producto_id ON detalle_venta FOR EACH ROW EXECUTE FUNCTION validar_venta();
CREATE FUNCTION registrar_precio() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO bitacora(actor,momento,producto_id,anterior,nuevo) VALUES(coalesce(nullif(current_setting('role'),'none'),session_user),clock_timestamp(),NEW.id,OLD.precioventa,NEW.precioventa);
 RETURN NEW;
END $$;
CREATE TRIGGER auditar AFTER UPDATE OF precioventa ON producto FOR EACH ROW WHEN(OLD.precioventa IS DISTINCT FROM NEW.precioventa) EXECUTE FUNCTION registrar_precio();
CREATE FUNCTION ajustar_stock() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP <> 'INSERT' THEN UPDATE existencias SET unidades=unidades-OLD.disponibles WHERE producto_id=OLD.producto_id; END IF;
 IF TG_OP <> 'DELETE' THEN
   INSERT INTO existencias VALUES(NEW.producto_id,NEW.disponibles) ON CONFLICT(producto_id) DO UPDATE SET unidades=existencias.unidades+excluded.unidades;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER stock AFTER INSERT OR DELETE OR UPDATE OF disponibles,producto_id ON lote FOR EACH ROW EXECUTE FUNCTION ajustar_stock();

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
