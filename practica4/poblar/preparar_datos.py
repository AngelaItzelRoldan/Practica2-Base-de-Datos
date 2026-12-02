"""Prepara los CSV que carga el script de poblado (practica4/datos/limpio/).

Entradas (practica4/datos/crudo/):
  cofepris_lmr_2025_02.csv                  Listado de Medicamentos de Referencia (COFEPRIS), 1,419 filas
  profeco_medicamentos_cdmx_oct2026.csv     Quien es Quien en los Precios (PROFECO), medicamentos CDMX
  grupos_terapeuticos.csv                   principio activo -> grupo (derivado del Cuadro Basico 2017)

Salidas (practica4/datos/limpio/):
  categoria.csv, fabricante.csv, producto.csv, medicamento.csv, otro_producto.csv

Uso: python3 -I preparar_datos.py <carpeta_datos>
Es determinista: la misma entrada produce los mismos CSV (ids por orden alfabetico).
"""
import csv
import re
import statistics
import sys
import unicodedata
from collections import defaultdict
from pathlib import Path


def norm(s):
    s = unicodedata.normalize("NFKD", str(s).upper())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"\s+", " ", re.sub(r"[^A-Z0-9 ]", " ", s)).strip()


def leer(ruta):
    with open(ruta, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def escribir(ruta, columnas, filas):
    with open(ruta, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(columnas)
        w.writerows(filas)


def fraccion_limpia(f):
    """'I V' y 'V I' vienen de un salto de linea en el PDF; se normalizan a 'IV' y 'VI'."""
    f = re.sub(r"\s+", "", f)
    return {"IV": "IV", "VI": "VI"}.get(f, f)


def main(carpeta):
    base = Path(carpeta)
    lmr = leer(base / "crudo/cofepris_lmr_2025_02.csv")
    prof = leer(base / "crudo/profeco_medicamentos_cdmx_oct2026.csv")
    grupos = {r["principio_activo_norm"]: r["grupo"] for r in leer(base / "crudo/grupos_terapeuticos.csv")}
    salida = base / "limpio"
    salida.mkdir(exist_ok=True)

    # --- indices de COFEPRIS: por marca (denominacion distintiva) y por principio activo ---
    por_marca = defaultdict(list)
    por_pa = defaultdict(list)
    for r in lmr:
        r["fraccion"] = fraccion_limpia(r["fraccion"])
        por_marca[norm(r["denominacion_distintiva"])].append(r)
        por_pa[norm(r["farmacos"].split("/")[0])].append(r)

    # --- productos de PROFECO: una fila por (producto, presentacion, marca) con precio mediano ---
    precios = defaultdict(list)
    for r in prof:
        precios[(r["producto"].strip(), r["presentacion"].strip(), r["marca"].strip())].append(float(r["precio"]))

    def elegir(candidatos, texto):
        """Varios registros sanitarios para una misma marca: gana el que mas numeros de su concentracion
        aparecen en el nombre+presentacion de PROFECO; empate: el de numero menor en el listado."""
        nums = set(re.findall(r"\d+(?:\.\d+)?", texto))
        def puntos(r):
            return len(nums & set(re.findall(r"\d+(?:\.\d+)?", r["concentracion"])))
        return min(candidatos, key=lambda r: (-puntos(r), int(r["numero"])))

    def fraccion_mayoritaria(candidatos):
        """Para cruce por principio activo: fraccion mas comun entre sus registros; en empate, la que exige receta."""
        cuenta = defaultdict(int)
        for r in candidatos:
            cuenta[r["fraccion"]] += 1
        return max(cuenta, key=lambda f: (cuenta[f], f in ("I", "II", "III")))

    FORMA = re.compile(r"tablet|c[aá]psul|comprimid|soluci|suspensi|jarabe|crema|\bgel\b|ungü|gotas|gotero|ampolleta|"
                       r"inyect|jeringa|[oó]vulo|supositor|parche|polvo|granulad|aerosol|spray|gragea|pastilla|sobre|"
                       r"emulsi|inhalad|cartucho|dosificador|tubo|implante", re.I)

    productos = []
    for (nombre, pres, marca), lista in sorted(precios.items()):
        n = norm(nombre)
        reg = None
        origen = None
        fraccion = None
        if n in por_marca:
            reg, origen = elegir(por_marca[n], nombre + " " + pres), "marca"
            fraccion = reg["fraccion"]
        elif n in por_pa:
            reg, origen = None, "principio_activo"
            fraccion = fraccion_mayoritaria(por_pa[n])
            pa_ref = por_pa[n][0]["farmacos"]
        grupo = grupos.get(n) or (grupos.get(norm(reg["farmacos"].split("/")[0])) if reg else None)
        es_medicamento = origen is not None or grupo is not None or bool(FORMA.search(pres))
        productos.append({"nombre": nombre, "pres": pres, "marca": marca,
                          "precio": round(statistics.median(lista), 2), "n_precios": len(lista),
                          "reg": reg, "origen": origen, "fraccion": fraccion,
                          "pa": reg["farmacos"] if reg else (pa_ref if origen == "principio_activo" else None),
                          "grupo": grupo, "es_med": es_medicamento})

    # --- categoria ---
    SIN_GRUPO, NO_MED = "Medicamento sin grupo terapéutico", "Material de curación y otros"
    nombres_cat = sorted({p["grupo"] for p in productos if p["grupo"]} | {SIN_GRUPO, NO_MED})
    cat_id = {n: i for i, n in enumerate(nombres_cat, 1)}
    escribir(salida / "categoria.csv", ["id", "nombre", "descripcion", "estado"],
             [[cat_id[n], n,
               "Productos de PROFECO que no son medicamentos (material de curación, antisépticos, suplementos)" if n == NO_MED
               else "Medicamentos que no se ubicaron en el Cuadro Básico 2017" if n == SIN_GRUPO
               else "Grupo terapéutico del Cuadro Básico 2017", "ACTIVO"] for n in nombres_cat])

    # --- fabricante: titular COFEPRIS si hay registro; si no, la marca; si no, 'no identificado' ---
    def nombre_fab(p):
        if p["reg"]:
            return re.sub(r"\s+", " ", p["reg"]["titular"]).strip()
        if p["marca"].upper() != "S/M":
            return p["marca"]
        return "FABRICANTE NO IDENTIFICADO"

    fabs = sorted({nombre_fab(p) for p in productos})
    fab_id = {n: i for i, n in enumerate(fabs, 1)}
    escribir(salida / "fabricante.csv", ["id", "nombre", "correo", "sitioweb", "telefono", "pais", "estado", "codigopostal"],
             [[fab_id[n], n, "", "", "", "", "ACTIVO", ""] for n in fabs])

    # --- producto / medicamento / otro_producto ---
    filas_prod, filas_med, filas_otro = [], [], []
    for i, p in enumerate(productos, 1):
        reg = p["reg"]
        contenido = reg["concentracion"] if reg else ""
        cat = cat_id[p["grupo"]] if p["grupo"] else (cat_id[SIN_GRUPO] if p["es_med"] else cat_id[NO_MED])
        filas_prod.append([i, p["nombre"], p["pres"], contenido, f"{p['precio']:.2f}", "ACTIVO", cat, fab_id[nombre_fab(p)]])
        if p["es_med"]:
            pa = p["pa"] or p["nombre"]
            # requierereceta: segun el art. 226 de la Ley General de Salud, las fracciones I a IV exigen receta y las
            # fracciones V y VI son de venta sin receta. Sin cruce con COFEPRIS no se sabe y queda FALSE (DEFAULT).
            receta = p["fraccion"] in ("I", "II", "III", "IV")
            filas_med.append([i, pa, contenido, "true" if receta else "false"])
        else:
            texto = norm(p["nombre"])
            if re.search(r"ALCOHOL|AGUA OXIGENADA", texto):
                tipo = "Antiseptico"
            elif re.search(r"ALGODON|GASA|VENDA|VENDITAS", texto):
                tipo = "Material de curacion"
            elif re.search(r"SUPLEMENTO|ELECTROLITOS|SUEROX", texto):
                tipo = "Suplemento / hidratacion"
            elif re.search(r"SHAMPOO|ALOPECIA", texto):
                tipo = "Cuidado capilar"
            else:
                tipo = "Otro"
            unidad = p["pres"].split()[0][:30]
            filas_otro.append([i, tipo, unidad])
    escribir(salida / "producto.csv", ["id", "nombre", "presentacion", "contenido", "precioventa", "estado", "categoria_id", "fabricante_id"], filas_prod)
    escribir(salida / "medicamento.csv", ["producto_id", "principioactivo", "concentracion", "requierereceta"], filas_med)
    escribir(salida / "otro_producto.csv", ["producto_id", "tipoproducto", "unidadventa"], filas_otro)

    orig = defaultdict(int)
    for p in productos:
        orig[p["origen"] or "sin_cruce"] += 1
    print(f"productos PROFECO distintos: {len(productos)}")
    print(f"cruce con COFEPRIS: {dict(orig)}")
    print(f"medicamentos: {len(filas_med)}; otro_producto: {len(filas_otro)}; categorias: {len(nombres_cat)}; fabricantes: {len(fabs)}")
    print(f"con grupo terapeutico: {sum(1 for p in productos if p['grupo'])}")
    print("largo max contenido:", max((len(f[3]) for f in filas_prod), default=0),
          "| principioactivo:", max((len(f[1]) for f in filas_med), default=0))


if __name__ == "__main__":
    main(sys.argv[1])
