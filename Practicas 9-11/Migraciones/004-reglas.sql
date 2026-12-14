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
