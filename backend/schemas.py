"""Esquemas Pydantic de validacion estricta para las peticiones de entrada."""

from __future__ import annotations

import re
from datetime import date
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

LOTE_REGEX = re.compile(r"^[A-Z0-9][A-Z0-9-]{2,39}$")


def _clean_text(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = " ".join(value.split())
    return cleaned or None


class ProductoCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    nombre: str = Field(min_length=1, max_length=120)
    presentacion: str = Field(min_length=1, max_length=160)
    contenido: str | None = Field(default=None, max_length=160)
    precioventa: Decimal = Field(gt=Decimal("0"), le=Decimal("99999999.99"), decimal_places=2)
    estado: Literal["ACTIVO", "INACTIVO"] = "ACTIVO"
    categoria_id: int = Field(gt=0)
    fabricante_id: int = Field(gt=0)
    tipo: Literal["medicamento", "otro_producto"] = "medicamento"

    # Campos de medicamento
    principioactivo: str | None = Field(default=None, max_length=160)
    concentracion: str | None = Field(default=None, max_length=160)
    requierereceta: bool = False

    # Campos de otro_producto
    tipoproducto: str | None = Field(default=None, max_length=60)
    unidadventa: str | None = Field(default=None, max_length=30)

    @field_validator("nombre", "presentacion", mode="before")
    @classmethod
    def normalize_required_text(cls, value: object) -> str:
        if not isinstance(value, str):
            raise ValueError("El campo debe ser texto.")
        cleaned = _clean_text(value)
        if not cleaned:
            raise ValueError("El campo no puede estar vacío.")
        return cleaned

    @field_validator(
        "contenido",
        "principioactivo",
        "concentracion",
        "tipoproducto",
        "unidadventa",
        mode="before",
    )
    @classmethod
    def normalize_optional_text(cls, value: object) -> str | None:
        if value is None:
            return None
        if not isinstance(value, str):
            raise ValueError("El campo debe ser texto.")
        return _clean_text(value)

    @model_validator(mode="after")
    def validate_subtype_fields(self) -> "ProductoCreate":
        if self.tipo == "medicamento":
            if not self.principioactivo:
                raise ValueError("El principio activo es obligatorio para medicamentos.")
        else:
            if not self.tipoproducto or not self.unidadventa:
                raise ValueError(
                    "Tipo de producto y unidad de venta son obligatorios para otros productos."
                )
        return self


class LoteCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    producto_id: int = Field(gt=0)
    numerolote: str = Field(min_length=3, max_length=40)
    fechafabricacion: date
    fechacaducidad: date
    cantidadrecibida: int = Field(gt=0, le=1_000_000)
    disponibles: int | None = Field(default=None, ge=0, le=1_000_000)
    estado: Literal["DISPONIBLE", "AGOTADO", "VENCIDO", "RETIRADO"] = "DISPONIBLE"

    @field_validator("numerolote", mode="before")
    @classmethod
    def normalize_lote(cls, value: object) -> str:
        if not isinstance(value, str):
            raise ValueError("El número de lote debe ser texto.")
        cleaned = value.strip().upper()
        if not LOTE_REGEX.match(cleaned):
            raise ValueError(
                "El número de lote debe tener 3-40 caracteres (solo A-Z, 0-9 y guion)."
            )
        return cleaned

    @model_validator(mode="after")
    def validate_dates_and_quantities(self) -> "LoteCreate":
        if self.fechacaducidad <= self.fechafabricacion:
            raise ValueError("La fecha de caducidad debe ser posterior a la de fabricación.")
        if self.disponibles is None:
            self.disponibles = self.cantidadrecibida
        if self.disponibles > self.cantidadrecibida:
            raise ValueError("Las unidades disponibles no pueden ser mayores que las recibidas.")
        return self


class VentaCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    producto_id: int = Field(gt=0)
    cantidad: int = Field(gt=0, le=10_000)
    descuento: Decimal = Field(default=Decimal("0.00"), ge=Decimal("0"), decimal_places=2)
    metodopago: Literal["EFECTIVO", "TARJETA", "TRANSFERENCIA"] = "EFECTIVO"


class CompraCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    producto_id: int = Field(gt=0)
    cantidad: int = Field(gt=0, le=100_000)
    preciounitario: Decimal = Field(gt=Decimal("0"), le=Decimal("99999999.99"), decimal_places=2)
    descuento: Decimal = Field(default=Decimal("0.00"), ge=Decimal("0"), decimal_places=2)
    estado: Literal["PENDIENTE", "RECIBIDA"] = "RECIBIDA"
