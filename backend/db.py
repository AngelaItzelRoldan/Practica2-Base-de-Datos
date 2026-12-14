"""Pool de conexiones a PostgreSQL usando psycopg3."""

from __future__ import annotations

from contextlib import contextmanager
from typing import Iterator

from fastapi import HTTPException, status
from psycopg import Connection
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

from .config import settings

_pool: ConnectionPool | None = None


def init_pool() -> None:
    """Inicializa el pool de conexiones si DATABASE_URL esta configurada."""
    global _pool
    if not settings.database_url:
        _pool = None
        return
    _pool = ConnectionPool(
        conninfo=settings.database_url,
        min_size=1,
        max_size=5,
        timeout=10.0,
        open=True,
        kwargs={"row_factory": dict_row},
    )


def close_pool() -> None:
    """Cierra el pool de conexiones al apagar la aplicacion."""
    global _pool
    if _pool is not None:
        _pool.close()
        _pool = None


@contextmanager
def get_connection() -> Iterator[Connection]:
    """Entrega una conexion del pool con manejo automatico de commit/rollback."""
    if _pool is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="La base de datos no está configurada en el servidor.",
        )
    with _pool.connection() as conn:
        try:
            yield conn
            conn.commit()
        except Exception:
            conn.rollback()
            raise
