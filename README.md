# Farmacontrol

Transactional (OLTP) system for a pharmacy. It tracks **batches, expiration dates, purchases and sales**, and uses the **COFEPRIS** and **PROFECO** catalogs.

- **Production API:** https://practica2-base-de-datos.onrender.com
- **Database:** PostgreSQL 16 on Supabase (encrypted connection with `sslmode=require`)
- **Presentation video:** https://youtu.be/Csw7lIiGwYI

Spanish version: [README.es.md](README.es.md)

## Contents

1. [Own project: Farmacontrol](#own-project-farmacontrol)
2. [Assigned project: cloning a repository](#assigned-project-cloning-a-repository)

---

## Own project: Farmacontrol

### Technologies

| Layer | Technology |
|-------|------------|
| Backend | FastAPI + Uvicorn |
| Connector | Psycopg 3 (with connection pool) |
| Database | PostgreSQL 16 (Supabase) |
| Deployment | Render |
| Frontend | HTML, CSS and JavaScript, served by the API itself |

### Database design (Midterm 1)

- **Disjoint specialization:** a product is either a `medicamento` (medicine) or an `otro_producto` (other product), never both, with no null fields.
- **Third Normal Form (3NF):** 10 tables with no transitive dependencies. For example, `producto` does not repeat the manufacturer or category name, because they live in their own tables.
- **Batch control:** each batch stores its expiration date and stock, linked to `detalle_compra`.
- **Historical price:** `detalle_compra` stores the line price at purchase time, not the product's current price.
- Dependency details are in [`normalizacion.md`](practica%206_8/normalizacion.md).

### Cloud architecture (Midterm 2)

```
Web app  ──►  FastAPI API (Render)  ──SSL──►  PostgreSQL (Supabase)
```

**Persistence test:**

1. A sale is registered from the "New sale" form.
2. The API receives `POST /api/ventas` and responds `201 Created`.
3. In Supabase, `SELECT * FROM venta ORDER BY id DESC LIMIT 5;` shows the saved sale.

### Main endpoints

| Method | Route | Description |
|--------|-------|-------------|
| GET | `/api/ventas` | Lists sales with their products (`limit` from 1 to 500) |
| POST | `/api/ventas` | Registers a sale |
| GET / POST | `/api/compras` | Purchases |
| GET | `/api/lotes` | Batches and expiration dates |
| GET | `/api/productos` | Product catalog |
| GET | `/api/categorias` | Categories |
| GET | `/api/fabricantes` | Manufacturers |

Write operations go through access validation, rate limiting and security headers.

### Repository structure

| Folder | Contents |
|--------|----------|
| `Migraciones/` | Scripts to create and modify the tables |
| `base/` | Database design |
| `datos/` | Seed data |
| `Consultas/` | SQL queries |
| `pruebas_sql/` | SQL tests |
| `Individual/` | Individual assignments |
| `practica 6_8/` | Test environment (Dockerfile) and documentation |

### How to clone and run it locally

**Requirements:** Git, Python 3.12 and a PostgreSQL database (your own Supabase project or a local installation).

**1. Clone the repository**

```bash
git clone https://github.com/AngelaitzelRoldan/Practica2-Base-de-Datos.git
cd Practica2-Base-de-Datos
```

**2. Install dependencies**

```bash
pip install -r requirements.txt
```

**3. Configure the database connection**

The repository includes an example file, `.env.example`. Copy it as `.env` and replace the values with those of your database:

```bash
# Windows (PowerShell)
copy .env.example .env

# Mac / Linux
cp .env.example .env
```

```
DATABASE_URL=postgresql://user:password@host:5432/postgres?sslmode=require
```

The `.env` file contains private data and is **not uploaded to GitHub**.

**4. Create the tables**

Run the scripts in the `Migraciones/` folder on your database (for example, from the Supabase SQL Editor) and, if you want sample data, those in `datos/`.

**5. Start the server**

```bash
uvicorn backend.main:app --reload
```

Open `http://127.0.0.1:8000/api/ventas` to check that it responds.

**Just want to try it without installing anything?** Use the deployed API: https://practica2-base-de-datos.onrender.com/api/ventas

---

## Assigned project: cloning a repository

As the assigned project, the repository **Data_Warehouse_ZMVM** was cloned and reviewed. It is an extended water data warehouse for the Mexico City Metropolitan Area.

- **Original repository:** https://github.com/gabrielhuav/Data_Warehouse_ZMVM

### How it was cloned

```bash
git clone https://github.com/gabrielhuav/Data_Warehouse_ZMVM.git
cd Data_Warehouse_ZMVM
code .
```

The clone was done from PowerShell in the local working folder and finished successfully (objects received and deltas resolved at 100%). The folder was then opened in Visual Studio Code.

### What it contains

| Folder / file | Contents |
|---------------|----------|
| `warehouse/` and `warehouse_ampliado/` | Base data warehouse and extended version |
| `scripts/` | Loading and processing scripts |
| `evaluacion-ml/` | Machine learning evaluation |
| `reports/` | Reports |
| `ijcopi/` | Material for the IJCOPI version |
| `assets/` | Site resources |
| `DDL_PostgresSQL.sql` | Table definitions for PostgreSQL |
| `DML_ANSISQL.sql` | Data manipulation in standard SQL |

### What was learned

- Cloning a remote repository with `git clone` and opening it in an editor.
- Exploring the structure of a data warehouse project (DDL, DML, scripts and reports).
- Telling apart a transactional schema (Farmacontrol) from an analytical one (data warehouse).
