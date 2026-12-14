-- permisos.sql: tres roles con minimo privilegio. Las contrasenas llegan por variables de psql
-- (que cargar.sh toma del entorno); no hay contrasenas en el repositorio.
-- Variables: pw_admin, pw_app, pw_consulta
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', r, p)
FROM (VALUES ('farmacia_admin', :'pw_admin'), ('farmacia_app', :'pw_app'), ('farmacia_consulta', :'pw_consulta')) v(r, p)
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v.r)
\gexec
SELECT format('ALTER ROLE %I PASSWORD %L', r, p)
FROM (VALUES ('farmacia_admin', :'pw_admin'), ('farmacia_app', :'pw_app'), ('farmacia_consulta', :'pw_consulta')) v(r, p)
\gexec

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM farmacia_admin, farmacia_app, farmacia_consulta;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE :"DBNAME" TO farmacia_admin, farmacia_app, farmacia_consulta;
GRANT USAGE ON SCHEMA public TO farmacia_admin, farmacia_app, farmacia_consulta;

-- consulta: solo lectura en todas las tablas
GRANT SELECT ON ALL TABLES IN SCHEMA public TO farmacia_consulta;

-- app (caja y almacen): lee todo; escribe solo lo operativo (ventas, compras, lotes). El catalogo lo administra el admin.
GRANT SELECT ON ALL TABLES IN SCHEMA public TO farmacia_app;
GRANT INSERT, UPDATE ON venta, detalle_venta, compra, detalle_compra, lote TO farmacia_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO farmacia_app;

-- admin: control total
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO farmacia_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO farmacia_admin;
