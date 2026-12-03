SELECT id,nombre FROM producto WHERE id IN (SELECT producto_id FROM medicamento WHERE requierereceta) ORDER BY id;
