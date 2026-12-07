# Despliegue seguro de Farmacontrol (Nube y Local)

## 1. Medidas de seguridad implementadas

1. **Cero contraseñas en el repositorio:** `.gitignore` bloquea `.env` y `data/`. Las credenciales solo se configuran en `.env` local o en las variables secretas del proveedor en la nube (`DATABASE_URL`, `WRITE_ACCESS_KEY`).
2. **Protección contra SQL Injection:** Todas las consultas en `backend/main.py` usan marcadores parametrizados (`%s`) de `psycopg`, nunca concatenación de cadenas.
3. **Validación estricta de entrada:** `backend/schemas.py` valida tipos, rangos numéricos, longitudes máximas y expresiones regulares (como el formato de `numerolote`) con `extra="forbid"` antes de tocar la base de datos.
4. **Cálculo de montos en el servidor:** Al registrar ventas, el precio unitario se consulta directo desde PostgreSQL y el subtotal/total se calculan en el backend para evitar manipulación de precios desde el navegador.
5. **Protección contra XSS y Clickjacking:** `backend/security.py` agrega `Content-Security-Policy`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff` y `Referrer-Policy`. Además, `docs/script.js` escapa todos los valores dinámicos antes de renderizar HTML.
6. **Rate Limiting y límite de tamaño:** Se bloquean peticiones JSON mayores a 32 KB (HTTP 413) y se limita el número de lecturas y escrituras por IP por minuto (HTTP 429).
7. **Mínima exposición de datos y errores:**
   - `/api/fabricantes` omite `correo`, `telefono` y `codigopostal`.
   - En `ENVIRONMENT=production`, `/api/docs`, `/api/redoc` y `/api/openapi.json` se desactivan.
   - Los errores de PostgreSQL se traducen a mensajes genéricos en español sin filtrar SQL, nombres de restricciones ni rutas internas.
8. **Clave de escritura opcional (`WRITE_ACCESS_KEY`):** Si la configuras, cualquier `POST` exige la cabecera `X-Access-Key` (comparada en tiempo constante con `hmac.compare_digest`). Si la dejas vacía, el formulario abre directo para que el profesor pruebe con protección de rate limit.

---

## 2. Subir a la nube (PostgreSQL en Neon/Supabase + Web en Render)

### Paso A: Base de datos en la nube (Neon)
1. Crea una cuenta gratuita en [Neon](https://neon.tech) y crea un proyecto PostgreSQL.
2. Copia tu `DATABASE_URL` (asegúrate de que termine con `?sslmode=require`).
3. Si tus datos están en tu Docker local y quieres pasarlos completos a Neon:
   ```powershell
   # Exportar esquema y datos desde tu PostgreSQL local (ajusta usuario/puerto si cambiaron)
   docker exec -t practica1 pg_dump -U postgres -d postgres --no-owner --no-acl -f /tmp/backup.sql
   docker cp practica1:/tmp/backup.sql backup.sql
   # Importar en Neon (NUNCA subas backup.sql a Git)
   psql "TU_DATABASE_URL_DE_NEON" -f backup.sql
   ```
   *(O ejecuta `esquema.sql` / `practica4/poblar/cargar.sql` directamente contra Neon).*

### Paso B: Backend + Frontend en Render
1. Sube tus cambios a GitHub (verifica con `git status` que **no** exista ningún `.env` ni `backup.sql`).
2. En [Render](https://render.com), crea un **New Blueprint** (usando `render.yaml`) o un **New Web Service** conectado a tu repositorio:
   - **Build Command:** `pip install -r requirements.txt`
   - **Start Command:** `uvicorn backend.main:app --host 0.0.0.0 --port $PORT`
3. En **Environment Variables** de Render agrega:
   - `DATABASE_URL` = tu cadena de Neon (`postgresql://...?sslmode=require`)
   - `ENVIRONMENT` = `production`
   - `WRITE_ACCESS_KEY` = *(opcional: una clave para el profesor si quieres restringir quién inserta registros)*
4. Render te dará un enlace HTTPS público (ej. `https://farmacontrol-web.onrender.com`) que sirve la interfaz y la API juntas.

---

## 3. Ejecutar en local

1. Copia `.env.example` a `.env` y coloca tu `DATABASE_URL` local (ej. `postgresql://postgres:TU_PASSWORD@localhost:5432/postgres`).
2. Crea entorno virtual e instala dependencias:
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```
3. Inicia el servidor:
   ```powershell
   uvicorn backend.main:app --reload --port 8000
   ```
4. Abre `http://localhost:8000`.
