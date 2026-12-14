"""Genera las tablas que NINGUNA fuente publica: compra, detalle_compra, lote, venta, detalle_venta.
Motivo: ni COFEPRIS ni PROFECO publican las operaciones internas de una farmacia (tickets, lotes de un almacen
privado). Se generan sobre el catalogo y los precios reales, con semilla fija (resultado repetible).
Uso: python3 -I generar_sintetico.py <carpeta_datos>
"""
import csv
import random
import sys
from datetime import date, datetime, timedelta
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path

SEMILLA = 20261130
N_COMPRAS, N_VENTAS = 300, 1000
IVA = Decimal("0.16")  # los medicamentos tasa 0 %; el resto de productos 16 %
CORTE = date(2026, 10, 30)  # ultima fecha de precios de PROFECO


def d(x):
    return Decimal(str(x)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def escribir(ruta, columnas, filas):
    with open(ruta, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(columnas)
        w.writerows(filas)


def main(carpeta):
    base = Path(carpeta) / "limpio"
    rnd = random.Random(SEMILLA)
    productos = list(csv.DictReader(open(base / "producto.csv", encoding="utf-8")))
    es_otro = {r["producto_id"] for r in csv.DictReader(open(base / "otro_producto.csv", encoding="utf-8"))}
    precio = {p["id"]: d(p["precioventa"]) for p in productos}
    ids = [p["id"] for p in productos]
    pesos = [1 / float(precio[i]) ** 0.5 for i in ids]  # lo barato se mueve mas

    def elegir(n):
        escogidos = []
        while len(escogidos) < n:
            x = rnd.choices(ids, pesos)[0]
            if x not in escogidos:
                escogidos.append(x)
        return escogidos

    def totales(lineas):
        """lineas: [(producto_id, cantidad, preciounitario, descuento)] -> subtotal, descuento, impuesto, total"""
        bruto = sum(c * pu for _, c, pu, _ in lineas)
        desc = sum(ds for *_, ds in lineas)
        imp = sum((c * pu - ds) * IVA for pid, c, pu, ds in lineas if pid in es_otro)
        return d(bruto), d(desc), d(imp), d(bruto) - d(desc) + d(imp)

    compras, dcompras, lotes = [], [], []
    usados = set()
    for cid in range(1, N_COMPRAS + 1):
        fecha = date(2026, 1, 5) + timedelta(days=rnd.randint(0, 278))
        estado = rnd.choices(["RECIBIDA", "PENDIENTE", "ANULADA"], [90, 5, 5])[0]
        lineas = []
        for pid in elegir(rnd.randint(2, 6)):
            cant = rnd.randint(10, 200)
            pu = d(precio[pid] * d(rnd.uniform(0.60, 0.80)))
            ds = d(cant * pu * Decimal("0.05")) if rnd.random() < 0.2 else d(0)
            lineas.append((pid, cant, pu, ds))
            dcompras.append([cid, pid, cant, pu, ds])
            if estado == "RECIBIDA":
                fab = fecha - timedelta(days=rnd.randint(20, 120))
                cad = fab + timedelta(days=rnd.randint(730, 1095))
                num = f"L{fecha:%y%m}-{pid}-{rnd.randint(1000, 9999)}"
                while (pid, num) in usados:
                    num = f"L{fecha:%y%m}-{pid}-{rnd.randint(1000, 9999)}"
                usados.add((pid, num))
                disp = rnd.choice([0, rnd.randint(0, cant), rnd.randint(0, cant), cant])
                est = "AGOTADO" if disp == 0 else ("VENCIDO" if cad < CORTE else "DISPONIBLE")
                lotes.append([pid, num, "" if rnd.random() < 0.03 else cid, fab, cad, cant, disp, est])
        sub, desc, imp, tot = totales(lineas)
        compras.append([cid, fecha, sub, desc, imp, tot, estado])
    # un lote sin compra (compra_id vacio) es inventario inicial; si compra_id es vacio no hay FK compuesta que cumplir

    ventas, dventas = [], []
    for vid in range(1, N_VENTAS + 1):
        momento = datetime(2026, 10, 16, 8) + timedelta(days=rnd.randint(0, 14), minutes=rnd.randint(0, 14 * 60))
        lineas = []
        for pid in elegir(rnd.choices([1, 2, 3, 4, 5], [30, 30, 20, 12, 8])[0]):
            cant = rnd.choices([1, 2, 3], [70, 22, 8])[0]
            pu = precio[pid]
            ds = d(cant * pu * Decimal(str(rnd.choice([0.05, 0.10])))) if rnd.random() < 0.10 else d(0)
            lineas.append((pid, cant, pu, ds))
            dventas.append([vid, pid, cant, pu, ds])
        sub, desc, imp, tot = totales(lineas)
        pago = rnd.choices(["EFECTIVO", "TARJETA", "TRANSFERENCIA"], [50, 40, 10])[0]
        estado = rnd.choices(["COMPLETADA", "ANULADA"], [97, 3])[0]
        ventas.append([vid, momento.strftime("%Y-%m-%d %H:%M:%S"), sub, desc, imp, tot, pago, estado])

    escribir(base / "compra.csv", ["id", "fecha", "subtotal", "descuento", "impuesto", "total", "estado"], compras)
    escribir(base / "detalle_compra.csv", ["compra_id", "producto_id", "cantidad", "preciounitario", "descuento"], dcompras)
    escribir(base / "lote.csv", ["producto_id", "numerolote", "compra_id", "fechafabricacion", "fechacaducidad",
                                 "cantidadrecibida", "disponibles", "estado"], lotes)
    escribir(base / "venta.csv", ["id", "fechahora", "subtotal", "descuento", "impuesto", "total", "metodopago", "estado"], ventas)
    escribir(base / "detalle_venta.csv", ["venta_id", "producto_id", "cantidad", "preciounitario", "descuento"], dventas)
    print(f"compra {len(compras)}, detalle_compra {len(dcompras)}, lote {len(lotes)}, venta {len(ventas)}, detalle_venta {len(dventas)}")


if __name__ == "__main__":
    main(sys.argv[1])
