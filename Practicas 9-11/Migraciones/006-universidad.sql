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
