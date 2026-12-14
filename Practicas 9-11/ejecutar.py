"""Ejecutar únicamente en el clúster desechable de Compose."""
import csv, io, json, os, re, subprocess
from pathlib import Path
from decimal import Decimal, InvalidOperation

def read(name):
    return Path(name).read_text(encoding="utf-8")
def write(name, data):
    Path(name).write_text(data, encoding="utf-8")
def psql(db, *args, log=None):
    proc = subprocess.run(["psql","-X","-v","ON_ERROR_STOP=1","-d",db,*args],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8")
    print(proc.stdout, flush=True)
    if log:
        write("evidencias/"+log,proc.stdout)
    proc.check_returncode()
    return proc.stdout

def university():
    return re.findall(r"^-- (\d+)\. (.*?)\n([^;]+;)",read("cuestionario-21-40.sql"),re.M)

def performance():
    def plan(name):
        return json.loads(read("evidencias/"+name+".json"))[0]
    def nodes(node):
        return [node["Node Type"]]+[x for c in node.get("Plans",[]) for x in nodes(c)]
    before,after,unused,insert=map(plan,["antes","despues","sin-uso","insercion"])
    a,b=before["Execution Time"],after["Execution Time"]
    factor=f"{a/b:.2f}" if b else "indeterminado por resolución de reloj"
    report=["# Rendimiento real · PostgreSQL","",f"150 000 filas. Antes {a} ms, después {b} ms. Cociente antes/después = {factor}. Un valor menor que uno indica ralentización.",
            f"Índice en bytes: {read('evidencias/bytes.txt').strip()}. Inserción de 10 000 filas con índice: {insert['Execution Time']} ms. Se revierte al finalizar.",
            "El índice B-tree permite buscar una referencia puntual sin recorrer la tabla si el optimizador lo elige. Cada alta también actualiza el índice. El filtro por cantidad no condiciona referencia. Las lecturas de caché y la carga del servidor afectan las mediciones. Los comandos completos están en reconstruir.sql."]
    for label,p in zip(["Antes","Después","Filtro por cantidad","Inserción"],[before,after,unused,insert]):
        report.extend(["","## "+label,""," → ".join(nodes(p["Plan"])),"","~~~json",json.dumps(p,indent=2),"~~~"])
    write("rendimiento.md","\n".join(report))

def main():
    if os.getenv("PGHOST")!="postgres":
        raise RuntimeError("Usar el servicio aislado de Compose")
    Path("evidencias").mkdir(exist_ok=True)
    for n in (1,):
        psql("postgres","-f","reconstruir.sql",log=f"corrida-{n}.txt")
    performance()
    psql("postgres","-f","universidad/DDL.sql")
    psql("universidad_avanzada","-f","universidad/DML.sql")
    psql("postgres","-c","DROP DATABASE IF EXISTS agua911")
    psql("postgres","-c","CREATE DATABASE agua911")
    for file in sorted(Path("agua/ddl").glob("*.sql"))+sorted(Path("agua/etl").glob("*.sql")):
        psql("agua911","-f",str(file))

    idx=json.loads(read("indice.json"))

    def execute(name,code,question,sql):
        print(code,question)
        out=psql(name,"--csv","-c",sql)
        write("evidencias/"+code+".csv",out)
        return list(csv.reader(io.StringIO(out)))[1:]
    def group(items,name):
        for item in items:
            code=item["code"]
            sql=read("consultas/"+code+".sql")
            rows=execute(name,code,item["preg"],sql)
            if code.startswith("T"):
                expected=list(csv.reader(io.StringIO(read("base/"+code+".csv"))))[1:]
                if sorted(rows)!=sorted(expected):
                    raise ValueError("Diferencia frente a RelaX "+code)
    group(idx[36:41],"farmacia_911")
    group(idx[:27],"farmacia_911")
    questions=university()
    if len(questions)!=20:
        raise ValueError("Se requieren 20 preguntas")
    for code,question,sql in questions:
        execute("universidad_avanzada","U"+code,question,sql)
    group(idx[41:],"agua911")
    group(idx[27:36],"farmacia_911")
    print("FIN: consultas y pruebas completadas")
if __name__=="__main__":
    main()
