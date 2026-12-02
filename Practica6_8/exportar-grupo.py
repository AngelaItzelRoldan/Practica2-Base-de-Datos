"""Run from practica6-8. PostgreSQL TEMP VIEWs share one consistent sample."""
import csv
import json
import os
import subprocess
from collections import Counter
from decimal import Decimal
from pathlib import Path

import psycopg

ROOT = Path(__file__).resolve().parents[1]
COLUMNS = json.loads((ROOT / "relax/columnas.json").read_text(encoding="utf-8"))
KEYS = {"detalle_compra": "compra_id, producto_id", "detalle_venta": "venta_id, producto_id",
        "lote": "producto_id, numerolote", "medicamento": "producto_id", "otro_producto": "producto_id"}
FILTERS = {
    "producto": "categoria_id IN (SELECT id FROM categoria) AND fabricante_id IN (SELECT id FROM fabricante)",
    "medicamento": "producto_id IN (SELECT id FROM producto)",
    "otro_producto": "producto_id IN (SELECT id FROM producto)",
    "detalle_compra": "compra_id IN (SELECT id FROM compra) AND producto_id IN (SELECT id FROM producto)",
    "detalle_venta": "venta_id IN (SELECT id FROM venta) AND producto_id IN (SELECT id FROM producto)",
    "lote": "producto_id IN (SELECT id FROM producto) AND (compra_id IS NULL OR (compra_id,producto_id) IN (SELECT compra_id,producto_id FROM detalle_compra))",
}


def connect(host, db):
    return psycopg.connect(host=host, dbname=db, user=os.environ["POSTGRES_USER"],
                           password=os.environ["POSTGRES_PASSWORD"])


def literal(value, kind):
    if value is None:
        return "null"
    if kind == "boolean":
        return str(value).lower()
    if kind == "string":
        return "'" + str(value).replace("\\", "\\\\").replace("'", "\\'") + "'"
    return str(value)


def export_group(db):
    lines = ["group: Farmacontrol", ""]
    for table, cols in COLUMNS.items():
        order = KEYS.get(table, "id")
        where = FILTERS.get(table, "TRUE")
        db.execute(f"CREATE TEMP VIEW {table} AS SELECT * FROM public.{table} WHERE {where} ORDER BY {order} LIMIT 30")
        data = db.execute(f"SELECT * FROM {table} ORDER BY {order}").fetchall()
        if len(data) < 10:
            raise ValueError(f"{table}: sólo {len(data)} filas compatibles con la muestra; revisar selección y datos")
        lines.extend([f"{table} = {{", ", ".join(f"{c}:{k}" for c,k in cols)])
        lines.extend(", ".join(literal(v,k) for v,(_,k) in zip(row,cols)) for row in data)
        lines.extend(["}", ""])
    path = ROOT / "relax/grupo.txt"
    tmp = path.with_suffix(".tmp")
    tmp.write_text("\n".join(lines), encoding="utf-8")
    tmp.replace(path)


def run(db, code, question, expression, path):
    print(f"\n{code}. {question}\n{expression}", flush=True)
    cursor = db.execute(path.read_text(encoding="utf-8"))
    header = [col.name for col in cursor.description]
    print(" | ".join(header))
    with (ROOT / f"evidencias/{code}-sql.csv").open("w", newline="", encoding="utf-8") as output:
        writer = csv.writer(output)
        writer.writerow(header)
        rows = cursor.fetchall()
        for row in rows:
            print(" | ".join("NULL" if x is None else str(x) for x in row))
            writer.writerow(row)
    return rows


def comparable(row):
    return tuple(float(v) if isinstance(v, Decimal) else v for v in row)


if __name__ == "__main__":
    (ROOT / "evidencias").mkdir(exist_ok=True)
    with connect(os.environ["PGHOST"], os.environ["POSTGRES_DB"]) as db:
        db.execute("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ")
        export_group(db)
        subprocess.run(["node", str(ROOT / "relax/ejecutar.cjs")], check=True)
        algebra_rows = json.loads((ROOT / "evidencias/relax-resultados.json").read_text(encoding="utf-8"))
        report = ["# Cotejo PostgreSQL y RelaX", "", "Se comparan todas las filas y sus multiplicidades, independientemente del orden.", "", "|Consulta|Filas SQL|Filas RelaX|Resultado|", "|---|---:|---:|---|"]
        for item in json.loads((ROOT / "consultas/indice.json").read_text(encoding="utf-8")):
            code = item["id"]
            rows = run(db, code, item["pregunta"], item["algebra"], ROOT / f"consultas/{code}.sql")
            if Counter(map(comparable, rows)) != Counter(map(tuple, algebra_rows[code])):
                raise ValueError(f"SQL y RelaX difieren en {code}")
            report.append(f"|{code}|{len(rows)}|{len(algebra_rows[code])}|Coinciden|")
        (ROOT / "evidencias/cotejo.md").write_text("\n".join(report) + "\n", encoding="utf-8")
    with connect("agua", "data_warehouse") as db:
        for i,(question,expr) in enumerate(json.loads((ROOT/"consultas/agua/indice.json").read_text(encoding="utf-8")),1):
            run(db, f"agua-{i:02}", question, expr, ROOT/f"consultas/agua/{i:02}.sql")
