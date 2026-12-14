"""API principal de Farmacontrol en FastAPI + PostgreSQL."""

from __future__ import annotations

from contextlib import asynccontextmanager
from decimal import Decimal
from typing import Any

from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from psycopg import Error as PsycopgError

from .config import DOCS_DIR, settings
from .db import close_pool, get_connection, init_pool
from .schemas import CompraCreate, LoteCreate, ProductoCreate, VentaCreate
from .security import (
    BodySizeAndRateLimitMiddleware,
    SecurityHeadersMiddleware,
    map_db_error,
    verify_write_access,
)


@asynccontextmanager
async def lifespan(_app: FastAPI):
    init_pool()
    try:
        yield
    finally:
        close_pool()


app = FastAPI(
    title="Farmacontrol API",
    version="1.0.0",
    lifespan=lifespan,
    docs_url=None if settings.is_production else "/api/docs",
    redoc_url=None if settings.is_production else "/api/redoc",
    openapi_url=None if settings.is_production else "/api/openapi.json",
)

app.add_middleware(SecurityHeadersMiddleware)
app.add_middleware(BodySizeAndRateLimitMiddleware)

if settings.allowed_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(settings.allowed_origins),
        allow_methods=["GET", "POST", "OPTIONS"],
        allow_headers=["Content-Type", "X-Access-Key"],
        allow_credentials=False,
    )


def _serialize_row(row: dict[str, Any]) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for key, val in row.items():
        if isinstance(val, Decimal):
            out[key] = float(val)
        elif hasattr(val, "isoformat"):
            out[key] = val.isoformat()
        else:
            out[key] = val
    return out


@app.get("/api/health")
def health_check() -> dict[str, str]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="No hay conexión con la base de datos.",
        ) from exc
    return {"status": "ok"}


@app.get("/api/config")
def public_config() -> dict[str, bool]:
    return {"requiresWriteKey": bool(settings.write_access_key)}


@app.get("/api/categorias")
def list_categorias() -> list[dict[str, Any]]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT id, nombre, descripcion, estado
                    FROM categoria
                    ORDER BY id ASC
                    """
                )
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.get("/api/fabricantes")
def list_fabricantes() -> list[dict[str, Any]]:
    # Se omiten correo, telefono y codigo postal para proteger datos de contacto.
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT id, nombre, pais, sitioweb, estado
                    FROM fabricante
                    ORDER BY id ASC
                    """
                )
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.get("/api/productos")
def list_productos(
    q: str | None = Query(default=None, max_length=100),
    categoria_id: int | None = Query(default=None, gt=0),
    limit: int = Query(default=500, ge=1, le=500),
) -> list[dict[str, Any]]:
    conditions: list[str] = []
    params: list[Any] = []

    if categoria_id is not None:
        conditions.append("p.categoria_id = %s")
        params.append(categoria_id)

    if q and q.strip():
        like = f"%{q.strip()}%"
        conditions.append(
            """(
                p.nombre ILIKE %s
                OR p.presentacion ILIKE %s
                OR COALESCE(m.principioactivo, '') ILIKE %s
                OR COALESCE(op.tipoproducto, '') ILIKE %s
                OR f.nombre ILIKE %s
            )"""
        )
        params.extend([like, like, like, like, like])

    where_sql = f"WHERE {' AND '.join(conditions)}" if conditions else ""
    params.append(limit)

    query = f"""
        SELECT
            p.id,
            p.nombre,
            p.presentacion,
            p.contenido,
            p.precioventa,
            p.estado,
            p.categoria_id,
            c.nombre AS categoria_nombre,
            p.fabricante_id,
            f.nombre AS fabricante_nombre,
            CASE
                WHEN m.producto_id IS NOT NULL THEN 'medicamento'
                WHEN op.producto_id IS NOT NULL THEN 'otro_producto'
                ELSE 'producto'
            END AS tipo,
            m.principioactivo,
            m.concentracion,
            COALESCE(m.requierereceta, FALSE) AS requierereceta,
            op.tipoproducto,
            op.unidadventa,
            COALESCE(inv.existencias, 0) AS existencias
        FROM producto p
        JOIN categoria c ON c.id = p.categoria_id
        JOIN fabricante f ON f.id = p.fabricante_id
        LEFT JOIN medicamento m ON m.producto_id = p.id
        LEFT JOIN otro_producto op ON op.producto_id = p.id
        LEFT JOIN (
            SELECT producto_id, SUM(disponibles) AS existencias
            FROM lote
            WHERE estado = 'DISPONIBLE'
            GROUP BY producto_id
        ) inv ON inv.producto_id = p.id
        {where_sql}
        ORDER BY p.id DESC
        LIMIT %s
    """

    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(query, params)
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.post(
    "/api/productos",
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(verify_write_access)],
)
def create_producto(payload: ProductoCreate) -> dict[str, Any]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO producto (
                        nombre, presentacion, contenido, precioventa,
                        estado, categoria_id, fabricante_id
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING id
                    """,
                    (
                        payload.nombre,
                        payload.presentacion,
                        payload.contenido,
                        payload.precioventa,
                        payload.estado,
                        payload.categoria_id,
                        payload.fabricante_id,
                    ),
                )
                row = cur.fetchone()
                new_id = row["id"]

                if payload.tipo == "medicamento":
                    cur.execute(
                        """
                        INSERT INTO medicamento (
                            producto_id, principioactivo, concentracion, requierereceta
                        )
                        VALUES (%s, %s, %s, %s)
                        """,
                        (
                            new_id,
                            payload.principioactivo,
                            payload.concentracion,
                            payload.requierereceta,
                        ),
                    )
                else:
                    cur.execute(
                        """
                        INSERT INTO otro_producto (
                            producto_id, tipoproducto, unidadventa
                        )
                        VALUES (%s, %s, %s)
                        """,
                        (
                            new_id,
                            payload.tipoproducto,
                            payload.unidadventa,
                        ),
                    )

                cur.execute(
                    """
                    SELECT
                        p.id, p.nombre, p.presentacion, p.contenido, p.precioventa,
                        p.estado, p.categoria_id, c.nombre AS categoria_nombre,
                        p.fabricante_id, f.nombre AS fabricante_nombre,
                        CASE
                            WHEN m.producto_id IS NOT NULL THEN 'medicamento'
                            ELSE 'otro_producto'
                        END AS tipo,
                        m.principioactivo, m.concentracion,
                        COALESCE(m.requierereceta, FALSE) AS requierereceta,
                        op.tipoproducto, op.unidadventa,
                        0 AS existencias
                    FROM producto p
                    JOIN categoria c ON c.id = p.categoria_id
                    JOIN fabricante f ON f.id = p.fabricante_id
                    LEFT JOIN medicamento m ON m.producto_id = p.id
                    LEFT JOIN otro_producto op ON op.producto_id = p.id
                    WHERE p.id = %s
                    """,
                    (new_id,),
                )
                created = cur.fetchone()
                return _serialize_row(created)
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.get("/api/lotes")
def list_lotes(limit: int = Query(default=500, ge=1, le=500)) -> list[dict[str, Any]]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT
                        l.producto_id,
                        p.nombre AS producto_nombre,
                        l.numerolote,
                        l.compra_id,
                        l.fechafabricacion,
                        l.fechacaducidad,
                        l.cantidadrecibida,
                        l.disponibles,
                        l.estado
                    FROM lote l
                    JOIN producto p ON p.id = l.producto_id
                    ORDER BY l.fechacaducidad ASC, l.producto_id ASC
                    LIMIT %s
                    """,
                    (limit,),
                )
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.post(
    "/api/lotes",
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(verify_write_access)],
)
def create_lote(payload: LoteCreate) -> dict[str, Any]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO lote (
                        producto_id, numerolote, compra_id,
                        fechafabricacion, fechacaducidad,
                        cantidadrecibida, disponibles, estado
                    )
                    VALUES (%s, %s, NULL, %s, %s, %s, %s, %s)
                    RETURNING
                        producto_id, numerolote, compra_id,
                        fechafabricacion, fechacaducidad,
                        cantidadrecibida, disponibles, estado
                    """,
                    (
                        payload.producto_id,
                        payload.numerolote,
                        payload.fechafabricacion,
                        payload.fechacaducidad,
                        payload.cantidadrecibida,
                        payload.disponibles,
                        payload.estado,
                    ),
                )
                row = cur.fetchone()
                return _serialize_row(row)
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.get("/api/compras")
def list_compras(limit: int = Query(default=200, ge=1, le=500)) -> list[dict[str, Any]]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT
                        c.id,
                        c.fecha,
                        c.subtotal,
                        c.descuento,
                        c.impuesto,
                        c.total,
                        c.estado,
                        COALESCE(
                            ARRAY_AGG(l.numerolote ORDER BY l.numerolote)
                            FILTER (WHERE l.numerolote IS NOT NULL),
                            ARRAY[]::text[]
                        ) AS lotes
                    FROM compra c
                    LEFT JOIN lote l ON l.compra_id = c.id
                    GROUP BY c.id, c.fecha, c.subtotal, c.descuento, c.impuesto, c.total, c.estado
                    ORDER BY c.fecha DESC, c.id DESC
                    LIMIT %s
                    """,
                    (limit,),
                )
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.post(
    "/api/compras",
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(verify_write_access)],
)
def create_compra(payload: CompraCreate) -> dict[str, Any]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT id FROM producto WHERE id = %s", (payload.producto_id,))
                if not cur.fetchone():
                    raise HTTPException(
                        status_code=status.HTTP_404_NOT_FOUND,
                        detail="El producto seleccionado no existe.",
                    )

                subtotal = (payload.preciounitario * payload.cantidad).quantize(Decimal("0.01"))
                descuento = payload.descuento.quantize(Decimal("0.01"))
                if descuento > subtotal:
                    raise HTTPException(
                        status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                        detail="El descuento no puede superar el subtotal de la compra.",
                    )
                total = (subtotal - descuento).quantize(Decimal("0.01"))

                cur.execute(
                    """
                    INSERT INTO compra (fecha, subtotal, descuento, impuesto, total, estado)
                    VALUES (CURRENT_DATE, %s, %s, 0.00, %s, %s)
                    RETURNING id, fecha, subtotal, descuento, impuesto, total, estado
                    """,
                    (subtotal, descuento, total, payload.estado),
                )
                compra_row = cur.fetchone()

                cur.execute(
                    """
                    INSERT INTO detalle_compra (
                        compra_id, producto_id, cantidad, preciounitario, descuento
                    )
                    VALUES (%s, %s, %s, %s, %s)
                    """,
                    (
                        compra_row["id"],
                        payload.producto_id,
                        payload.cantidad,
                        payload.preciounitario,
                        descuento,
                    ),
                )

                result = _serialize_row(compra_row)
                result["lotes"] = []
                return result
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.get("/api/ventas")
def list_ventas(limit: int = Query(default=200, ge=1, le=500)) -> list[dict[str, Any]]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT
                        v.id,
                        v.fechahora,
                        v.subtotal,
                        v.descuento,
                        v.impuesto,
                        v.total,
                        v.metodopago,
                        v.estado,
                        COALESCE(
                            ARRAY_AGG(p.nombre || ' x' || dv.cantidad ORDER BY p.nombre)
                            FILTER (WHERE p.nombre IS NOT NULL),
                            ARRAY[]::text[]
                        ) AS productos
                    FROM venta v
                    LEFT JOIN detalle_venta dv ON dv.venta_id = v.id
                    LEFT JOIN producto p ON p.id = dv.producto_id
                    GROUP BY v.id, v.fechahora, v.subtotal, v.descuento, v.impuesto, v.total, v.metodopago, v.estado
                    ORDER BY v.fechahora DESC, v.id DESC
                    LIMIT %s
                    """,
                    (limit,),
                )
                return [_serialize_row(r) for r in cur.fetchall()]
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


@app.post(
    "/api/ventas",
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(verify_write_access)],
)
def create_venta(payload: VentaCreate) -> dict[str, Any]:
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                # El precio se lee en el servidor para impedir manipulacion desde el cliente.
                cur.execute(
                    "SELECT id, nombre, precioventa, estado FROM producto WHERE id = %s",
                    (payload.producto_id,),
                )
                prod = cur.fetchone()
                if not prod:
                    raise HTTPException(
                        status_code=status.HTTP_404_NOT_FOUND,
                        detail="El producto seleccionado no existe.",
                    )
                if prod["estado"] != "ACTIVO":
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="No se puede vender un producto inactivo.",
                    )

                precio_unitario = Decimal(str(prod["precioventa"]))
                subtotal = (precio_unitario * payload.cantidad).quantize(Decimal("0.01"))
                descuento = payload.descuento.quantize(Decimal("0.01"))
                if descuento > subtotal:
                    raise HTTPException(
                        status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                        detail="El descuento no puede superar el subtotal de la venta.",
                    )
                total = (subtotal - descuento).quantize(Decimal("0.01"))

                cur.execute(
                    """
                    INSERT INTO venta (
                        fechahora, subtotal, descuento, impuesto, total, metodopago, estado
                    )
                    VALUES (CURRENT_TIMESTAMP, %s, %s, 0.00, %s, %s, 'COMPLETADA')
                    RETURNING id, fechahora, subtotal, descuento, impuesto, total, metodopago, estado
                    """,
                    (subtotal, descuento, total, payload.metodopago),
                )
                venta_row = cur.fetchone()

                cur.execute(
                    """
                    INSERT INTO detalle_venta (
                        venta_id, producto_id, cantidad, preciounitario, descuento
                    )
                    VALUES (%s, %s, %s, %s, %s)
                    """,
                    (venta_row["id"], payload.producto_id, payload.cantidad, precio_unitario, descuento),
                )

                result = _serialize_row(venta_row)
                result["productos"] = [f"{prod['nombre']} x{payload.cantidad}"]
                return result
    except HTTPException:
        raise
    except PsycopgError as exc:
        raise map_db_error(exc) from exc


if DOCS_DIR.is_dir():
    app.mount("/", StaticFiles(directory=str(DOCS_DIR), html=True), name="frontend")
