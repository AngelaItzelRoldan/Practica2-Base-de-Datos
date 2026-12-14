"""Configuracion segura mediante variables de entorno."""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
DOCS_DIR = BASE_DIR / "docs"

# Carga .env solo si existe (en la nube se inyectan variables desde el panel del proveedor).
load_dotenv(BASE_DIR / ".env", override=False)


def _parse_int(name: str, default: int, minimum: int = 1) -> int:
    raw = os.getenv(name, "").strip()
    if not raw:
        return default
    try:
        value = int(raw)
    except ValueError as exc:
        raise RuntimeError(f"La variable {name} debe ser un entero positivo.") from exc
    if value < minimum:
        raise RuntimeError(f"La variable {name} debe ser >= {minimum}.")
    return value


def _normalize_database_url(raw_url: str) -> str:
    url = raw_url.strip()
    if url.startswith("postgres://"):
        url = "postgresql://" + url[len("postgres://"):]
    return url


@dataclass(frozen=True)
class Settings:
    database_url: str
    write_access_key: str
    allowed_origins: tuple[str, ...]
    rate_limit_read_per_min: int
    rate_limit_write_per_min: int
    environment: str
    max_body_bytes: int = 32 * 1024  # 32 KB maximo por peticion JSON

    @property
    def is_production(self) -> bool:
        return self.environment == "production"


def load_settings() -> Settings:
    database_url = _normalize_database_url(os.getenv("DATABASE_URL", ""))
    origins_raw = os.getenv("ALLOWED_ORIGINS", "")
    origins = tuple(o.strip().rstrip("/") for o in origins_raw.split(",") if o.strip())
    env = os.getenv("ENVIRONMENT", "development").strip().lower() or "development"

    return Settings(
        database_url=database_url,
        write_access_key=os.getenv("WRITE_ACCESS_KEY", "").strip(),
        allowed_origins=origins,
        rate_limit_read_per_min=_parse_int("RATE_LIMIT_READ_PER_MIN", 120),
        rate_limit_write_per_min=_parse_int("RATE_LIMIT_WRITE_PER_MIN", 20),
        environment=env,
    )


settings = load_settings()
