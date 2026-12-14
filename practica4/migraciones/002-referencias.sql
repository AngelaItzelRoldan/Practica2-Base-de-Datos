-- 002-referencias.sql
-- Integridad referencial: indices en llaves foraneas, documentacion de cada accion y la regla de
-- especializacion de PRODUCTO (disjunta y total) que una llave foranea no puede expresar.

-- 1. Indices en las columnas hijas: PostgreSQL no los crea solo y sin ellos cada DELETE/UPDATE en la tabla
--    padre recorre toda la tabla hija para buscar referencias.
CREATE INDEX ix_producto_categoria   ON producto (categoria_id);
CREATE INDEX ix_producto_fabricante  ON producto (fabricante_id);
CREATE INDEX ix_detalle_compra_prod  ON detalle_compra (producto_id);
CREATE INDEX ix_detalle_venta_prod   ON detalle_venta (producto_id);
CREATE INDEX ix_lote_compra_producto ON lote (compra_id, producto_id);

-- 2. Acciones referenciales: cada una lleva su razon (se ve con \d+ y en la vista de comentarios)
COMMENT ON CONSTRAINT fk_producto_categoria  ON producto IS 'RESTRICT: no se borra una categoria con productos; UPDATE CASCADE: si cambia el id, se actualizan los productos';
COMMENT ON CONSTRAINT fk_producto_fabricante ON producto IS 'RESTRICT: no se borra un fabricante con productos (se marca INACTIVO); UPDATE CASCADE';
COMMENT ON CONSTRAINT fk_medicamento_producto ON medicamento IS 'CASCADE: el medicamento es parte del producto y no existe sin el';
COMMENT ON CONSTRAINT fk_otro_producto_producto ON otro_producto IS 'CASCADE: igual que medicamento';
COMMENT ON CONSTRAINT fk_dcompra_compra  ON detalle_compra IS 'CASCADE: las lineas son parte de la compra; borrar la compra borra sus lineas (si ya hay lotes de esa compra, RESTRICT de lote lo impide)';
COMMENT ON CONSTRAINT fk_dcompra_producto ON detalle_compra IS 'RESTRICT: un producto comprado alguna vez no se borra (historial)';
COMMENT ON CONSTRAINT fk_lote_producto ON lote IS 'RESTRICT: no se borra un producto con lotes en almacen';
COMMENT ON CONSTRAINT fk_lote_dcompra  ON lote IS 'RESTRICT: no se borra la linea de compra que origino un lote; compra_id NULL = inventario inicial (MATCH SIMPLE no exige la referencia)';
COMMENT ON CONSTRAINT fk_dventa_venta    ON detalle_venta IS 'CASCADE: las lineas son parte del ticket';
COMMENT ON CONSTRAINT fk_dventa_producto ON detalle_venta IS 'RESTRICT: un producto vendido alguna vez no se borra (historial de ventas)';

-- 3. Especializacion de PRODUCTO: disjunta (no puede ser medicamento y otro_producto a la vez) y total (debe ser uno de los dos)
CREATE FUNCTION fn_producto_disjunto() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_TABLE_NAME = 'medicamento' AND EXISTS (SELECT 1 FROM otro_producto WHERE producto_id = NEW.producto_id) THEN
    RAISE EXCEPTION 'El producto % ya es otro_producto; no puede ser medicamento', NEW.producto_id USING ERRCODE = 'integrity_constraint_violation';
  ELSIF TG_TABLE_NAME = 'otro_producto' AND EXISTS (SELECT 1 FROM medicamento WHERE producto_id = NEW.producto_id) THEN
    RAISE EXCEPTION 'El producto % ya es medicamento; no puede ser otro_producto', NEW.producto_id USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER tg_medicamento_disjunto   BEFORE INSERT OR UPDATE OF producto_id ON medicamento   FOR EACH ROW EXECUTE FUNCTION fn_producto_disjunto();
CREATE TRIGGER tg_otro_producto_disjunto BEFORE INSERT OR UPDATE OF producto_id ON otro_producto FOR EACH ROW EXECUTE FUNCTION fn_producto_disjunto();

CREATE FUNCTION fn_producto_total() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM producto WHERE id = NEW.id) THEN
    RETURN NULL; -- el producto se borro antes del COMMIT: no hay nada que revisar
  END IF;
  IF NOT EXISTS (SELECT 1 FROM medicamento WHERE producto_id = NEW.id)
     AND NOT EXISTS (SELECT 1 FROM otro_producto WHERE producto_id = NEW.id) THEN
    RAISE EXCEPTION 'El producto % no es medicamento ni otro_producto', NEW.id USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NULL;
END $$;

-- DEFERRABLE INITIALLY DEFERRED: se revisa al COMMIT, para poder insertar primero el producto y luego su subtipo
CREATE CONSTRAINT TRIGGER tg_producto_total AFTER INSERT ON producto DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION fn_producto_total();
