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
