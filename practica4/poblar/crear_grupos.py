"""Deriva grupos_terapeuticos.csv (principio activo -> grupo) del indice del Cuadro Basico y Catalogo 2017.
Solo se guarda el nombre del principio activo y el nombre del grupo; el PDF no se sube al repositorio.
Regla: si un principio activo aparece en varios grupos, se toma el de numero menor.
Uso: python3 -I crear_grupos.py <cuadro_basico.txt> <salida.csv>
"""
import csv
import re
import sys
import unicodedata


def norm(s):
    s = unicodedata.normalize("NFKD", s.upper())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"\s+", " ", re.sub(r"[^A-Z0-9 ]", " ", s)).strip()


def main(txt, salida):
    lineas = [l.rstrip("\n").split("\t", 1)[-1] for l in open(txt, encoding="utf-8")]
    grupo, nombres, items = None, {}, {}
    for pos in range(259, 1426):
        l = lineas[pos]
        m = re.match(r"Grupo N.\s*(\d+):\s*(.*)", l)
        if m:
            grupo = int(m.group(1))
            nombre = m.group(2).strip()
            if nombre.endswith((" y", ",")):  # el nombre del grupo continua en la linea siguiente
                nombre += " " + lineas[pos + 1].strip()
            nombres[grupo] = nombre
            continue
        s = l.strip()
        if not grupo or not s or s in ("Cuadro Básico", "Catálogo") or re.fullmatch(r"[IVXL]+", s):
            continue
        if (s[0].isupper() and s == s.upper()) or ", " in s:
            base = norm(s).split(",")[0].strip()
            if base and (base not in items or grupo < items[base]):
                items[base] = grupo
    with open(salida, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["principio_activo_norm", "grupo"])
        for k in sorted(items):
            w.writerow([k, nombres[items[k]]])
    print(f"grupos: {len(nombres)}; principios activos: {len(items)}")
    print(sorted(set(nombres.values())))


if __name__ == "__main__":
    main(*sys.argv[1:3])
