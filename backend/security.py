"""Medidas de seguridad HTTP, limitacion de tasa y manejo seguro de errores."""

from __future__ import annotations

import hmac
import threading
import time
from collections import deque
from typing import Callable

from fastapi import Header, HTTPException, Request, status
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.responses import Response

from .config import settings

WRITE_METHODS = {"POST", "PUT", "PATCH", "DELETE"}

CSP_POLICY = (
    "default-src 'self'; "
    "script-src 'self'; "
    "style-src 'self'; "
    "img-src 'self' data:; "
    "connect-src 'self'; "
    "font-src 'self'; "
    "object-src 'none'; "
    "frame-ancestors 'none'; "
    "base-uri 'self'; "
    "form-action 'self'"
)


def get_client_ip(request: Request) -> str:
    """Obtiene la IP del cliente considerando proxies inversos (Render/Cloudflare)."""
    forwarded = request.headers.get("x-forwarded-for", "")
    if forwarded:
        first_ip = forwarded.split(",")[0].strip()
        if first_ip:
            return first_ip[:64]
    if request.client and request.client.host:
        return request.client.host[:64]
    return "unknown"


class SlidingWindowRateLimiter:
    """Limitador de peticiones por IP en ventana deslizante de 60 segundos."""

    def __init__(self, window_seconds: int = 60, max_tracked_keys: int = 5000) -> None:
        self._window = window_seconds
        self._max_keys = max_tracked_keys
        self._buckets: dict[str, deque[float]] = {}
        self._lock = threading.Lock()

    def allow(self, key: str, limit: int, now: float | None = None) -> tuple[bool, int]:
        current = time.monotonic() if now is None else now
        cutoff = current - self._window
        with self._lock:
            if len(self._buckets) >= self._max_keys and key not in self._buckets:
                self._prune_expired(cutoff)
                if len(self._buckets) >= self._max_keys:
                    oldest_key = next(iter(self._buckets))
                    del self._buckets[oldest_key]

            bucket = self._buckets.setdefault(key, deque())
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()

            if len(bucket) >= limit:
                retry_after = max(1, int(self._window - (current - bucket[0])) + 1)
                return False, retry_after

            bucket.append(current)
            return True, 0

    def _prune_expired(self, cutoff: float) -> None:
        stale = [k for k, q in self._buckets.items() if not q or q[-1] <= cutoff]
        for k in stale:
            del self._buckets[k]


rate_limiter = SlidingWindowRateLimiter()


class SecurityHeadersMiddleware(BaseHTTPMiddleware):
    """Agrega cabeceras defensivas contra XSS, clickjacking y MIME sniffing."""

    async def dispatch(self, request: Request, call_next: Callable) -> Response:
        response = await call_next(request)
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
        response.headers["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()"
        response.headers["Content-Security-Policy"] = CSP_POLICY
        if request.url.path.startswith("/api/"):
            response.headers["Cache-Control"] = "no-store"
        return response


class BodySizeAndRateLimitMiddleware(BaseHTTPMiddleware):
    """Limita tamano de payload JSON y frecuencia de peticiones por IP en /api/."""

    async def dispatch(self, request: Request, call_next: Callable) -> Response:
        path = request.url.path
        method = request.method.upper()

        if method in WRITE_METHODS:
            content_length = request.headers.get("content-length")
            if content_length:
                try:
                    if int(content_length) > settings.max_body_bytes:
                        return JSONResponse(
                            status_code=status.HTTP_413_CONTENT_TOO_LARGE,
                            content={"detail": "La solicitud excede el tamaño máximo permitido."},
                        )
                except ValueError:
                    return JSONResponse(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        content={"detail": "Encabezado Content-Length inválido."},
                    )

            body = await request.body()
            if len(body) > settings.max_body_bytes:
                return JSONResponse(
                    status_code=status.HTTP_413_CONTENT_TOO_LARGE,
                    content={"detail": "La solicitud excede el tamaño máximo permitido."},
                )

        if path.startswith("/api/"):
            ip = get_client_ip(request)
            is_write = method in WRITE_METHODS
            bucket_key = f"{'w' if is_write else 'r'}:{ip}"
            limit = (
                settings.rate_limit_write_per_min
                if is_write
                else settings.rate_limit_read_per_min
            )
            allowed, retry_after = rate_limiter.allow(bucket_key, limit)
            if not allowed:
                return JSONResponse(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    headers={"Retry-After": str(retry_after)},
                    content={
                        "detail": "Demasiadas peticiones en poco tiempo. Espera unos segundos e intenta de nuevo."
                    },
                )

        return await call_next(request)


def verify_write_access(x_access_key: str | None = Header(default=None)) -> None:
    """Exige clave de acceso si WRITE_ACCESS_KEY esta configurada en el entorno."""
    expected = settings.write_access_key
    if not expected:
        return
    provided = (x_access_key or "").strip()
    if not provided or not hmac.compare_digest(provided.encode("utf-8"), expected.encode("utf-8")):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Clave de acceso inválida o faltante para registrar cambios.",
        )


def map_db_error(exc: Exception) -> HTTPException:
    """Convierte errores de PostgreSQL en mensajes seguros sin filtrar detalles internos."""
    sqlstate = getattr(exc, "sqlstate", None) or ""
    diag = getattr(exc, "diag", None)
    constraint = (getattr(diag, "constraint_name", None) or "").lower()

    if sqlstate == "23505":  # unique_violation
        if "producto" in constraint:
            msg = "Ya existe un producto con ese nombre, presentación y fabricante."
        elif "lote" in constraint or "pk_lote" in constraint:
            msg = "Ese número de lote ya existe para el producto seleccionado."
        elif "categoria" in constraint:
            msg = "Ya existe una categoría con ese nombre."
        elif "fabricante" in constraint:
            msg = "Ya existe un fabricante con esos datos únicos."
        else:
            msg = "El registro viola una restricción de unicidad."
        return HTTPException(status_code=status.HTTP_409_CONFLICT, detail=msg)

    if sqlstate == "23503":  # foreign_key_violation
        return HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La categoría, fabricante o producto seleccionado no existe.",
        )

    if sqlstate == "23514":  # check_violation
        if "lote_fechas" in constraint:
            msg = "La fecha de caducidad debe ser posterior a la fecha de fabricación."
        elif "lote_cantidades" in constraint:
            msg = "Las unidades disponibles no pueden superar las recibidas y deben ser válidas."
        elif "lote_numero" in constraint:
            msg = "El número de lote debe tener de 3 a 40 caracteres en mayúsculas, números o guiones."
        elif "precio" in constraint:
            msg = "El precio debe ser mayor a cero."
        else:
            msg = "Uno de los valores no cumple las reglas de validación de la base de datos."
        return HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=msg)

    if sqlstate == "23502":  # not_null_violation
        return HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Faltan campos obligatorios para completar el registro.",
        )

    if sqlstate in {"22001", "22P02", "22003"}:  # data_exception
        return HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Uno de los datos supera la longitud permitida o tiene formato inválido.",
        )

    if sqlstate in {"23000", "P9001", "P9002", "P9003"}:
        return HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La operación fue rechazada por una regla de integridad del negocio.",
        )

    return HTTPException(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        detail="No se pudo completar la operación en la base de datos.",
    )
