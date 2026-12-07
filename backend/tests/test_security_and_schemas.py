"""Pruebas unitarias de seguridad, validacion de esquemas y configuracion."""

from __future__ import annotations

import os
import unittest
from datetime import date
from decimal import Decimal

from pydantic import ValidationError

from backend.config import _normalize_database_url
from backend.schemas import CompraCreate, LoteCreate, ProductoCreate, VentaCreate
from backend.security import SlidingWindowRateLimiter, map_db_error


class FakeDiag:
    def __init__(self, constraint_name: str) -> None:
        self.constraint_name = constraint_name


class FakePsycopgError(Exception):
    def __init__(self, sqlstate: str, constraint: str = "") -> None:
        super().__init__("SENSITIVE_SQL_DETAILS_SELECT_PASSWORD")
        self.sqlstate = sqlstate
        self.diag = FakeDiag(constraint)


class TestSecurityAndSchemas(unittest.TestCase):
    def test_normalize_postgres_url(self) -> None:
        self.assertEqual(
            _normalize_database_url("postgres://user:pass@host:5432/db"),
            "postgresql://user:pass@host:5432/db",
        )

    def test_producto_medicamento_valido(self) -> None:
        prod = ProductoCreate(
            nombre="  Paracetamol   500 mg ",
            presentacion="Caja con 20 tabletas",
            precioventa=Decimal("45.50"),
            categoria_id=1,
            fabricante_id=2,
            tipo="medicamento",
            principioactivo="Paracetamol",
            requierereceta=False,
        )
        self.assertEqual(prod.nombre, "Paracetamol 500 mg")
        self.assertEqual(prod.estado, "ACTIVO")

    def test_producto_rechaza_campos_extra_y_precio_cero(self) -> None:
        with self.assertRaises(ValidationError):
            ProductoCreate(
                nombre="X",
                presentacion="Caja",
                precioventa=Decimal("0"),
                categoria_id=1,
                fabricante_id=1,
                tipo="medicamento",
                principioactivo="Algo",
            )
        with self.assertRaises(ValidationError):
            ProductoCreate(
                nombre="X",
                presentacion="Caja",
                precioventa=Decimal("10.00"),
                categoria_id=1,
                fabricante_id=1,
                tipo="medicamento",
                principioactivo="Algo",
                id=999,  # extra forbid
            )

    def test_producto_otro_producto_requiere_tipo_y_unidad(self) -> None:
        with self.assertRaises(ValidationError):
            ProductoCreate(
                nombre="Gasas",
                presentacion="Paquete",
                precioventa=Decimal("25.00"),
                categoria_id=1,
                fabricante_id=1,
                tipo="otro_producto",
            )

    def test_lote_valida_formato_fechas_y_cantidades(self) -> None:
        lote = LoteCreate(
            producto_id=1,
            numerolote="l2612-abc",
            fechafabricacion=date(2026, 1, 1),
            fechacaducidad=date(2027, 1, 1),
            cantidadrecibida=50,
            disponibles=20,
        )
        self.assertEqual(lote.numerolote, "L2612-ABC")

        with self.assertRaises(ValidationError):
            LoteCreate(
                producto_id=1,
                numerolote="bad lote!",
                fechafabricacion=date(2026, 1, 1),
                fechacaducidad=date(2027, 1, 1),
                cantidadrecibida=10,
            )

        with self.assertRaises(ValidationError):
            LoteCreate(
                producto_id=1,
                numerolote="L2612-001",
                fechafabricacion=date(2027, 1, 1),
                fechacaducidad=date(2026, 1, 1),
                cantidadrecibida=10,
            )

    def test_venta_y_compra_no_aceptan_totales_ni_precios_en_venta(self) -> None:
        with self.assertRaises(ValidationError):
            VentaCreate(producto_id=1, cantidad=2, preciounitario=Decimal("0.01"))  # type: ignore[call-arg]
        compra = CompraCreate(
            producto_id=1,
            cantidad=5,
            preciounitario=Decimal("12.50"),
        )
        self.assertEqual(compra.estado, "RECIBIDA")

    def test_rate_limiter_bloquea_al_superar_limite(self) -> None:
        limiter = SlidingWindowRateLimiter(window_seconds=60)
        self.assertEqual(limiter.allow("w:1.2.3.4", 2, now=10.0), (True, 0))
        self.assertEqual(limiter.allow("w:1.2.3.4", 2, now=20.0), (True, 0))
        allowed, retry = limiter.allow("w:1.2.3.4", 2, now=30.0)
        self.assertFalse(allowed)
        self.assertGreaterEqual(retry, 1)
        # Ventana expira despues de 60s
        self.assertEqual(limiter.allow("w:1.2.3.4", 2, now=71.0), (True, 0))

    def test_map_db_error_no_filtra_detalles_internos(self) -> None:
        http_err = map_db_error(FakePsycopgError("23505", "uq_producto_nombre_pres_fab"))
        self.assertEqual(http_err.status_code, 409)
        self.assertNotIn("SENSITIVE", http_err.detail)
        self.assertNotIn("uq_producto", http_err.detail)


if __name__ == "__main__":
    unittest.main()
