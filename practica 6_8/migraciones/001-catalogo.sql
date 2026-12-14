-- Ejercicio 1.3: relación pedagógica construida a partir de filas existentes.
BEGIN;
CREATE SCHEMA ejercicio;
CREATE TABLE ejercicio.ficha AS SELECT p.id AS producto_id,p.nombre AS producto,p.categoria_id,c.nombre AS categoria FROM producto p JOIN categoria c ON c.id=p.categoria_id;
ALTER TABLE ejercicio.ficha ADD PRIMARY KEY(producto_id);
CREATE TABLE ejercicio.clase(categoria_id integer PRIMARY KEY,categoria varchar(80) NOT NULL UNIQUE);
INSERT INTO ejercicio.clase SELECT DISTINCT categoria_id,categoria FROM ejercicio.ficha;
CREATE TABLE ejercicio.articulo(producto_id integer PRIMARY KEY,producto varchar(120) NOT NULL,categoria_id integer NOT NULL REFERENCES ejercicio.clase);
INSERT INTO ejercicio.articulo SELECT producto_id,producto,categoria_id FROM ejercicio.ficha;
CREATE VIEW ejercicio.reconstruida AS SELECT producto_id,producto,categoria_id,categoria FROM ejercicio.articulo JOIN ejercicio.clase USING(categoria_id);
DO $$ BEGIN IF EXISTS ((TABLE ejercicio.ficha EXCEPT ALL TABLE ejercicio.reconstruida) UNION ALL (TABLE ejercicio.reconstruida EXCEPT ALL TABLE ejercicio.ficha)) THEN RAISE EXCEPTION 'Diferencias tras la descomposición'; END IF; END $$;
DROP TABLE ejercicio.ficha;
COMMIT;
