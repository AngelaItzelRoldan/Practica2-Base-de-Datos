"""Pruebas ASGI de la aplicacion FastAPI, cabeceras de seguridad y protecciones."""

from __future__ import annotations

import asyncio
import json
import unittest
from contextlib import contextmanager
from unittest.mock import patch

from backend import main
from backend.config import Settings


async def _asgi_request(
    app,
    method: str,
    path: str,
    headers: dict[str, str] | None = None,
    body: bytes = b"",
    client_ip: str = "198.51.100.10",
) -> tuple[int, dict[str, str], bytes]:
    raw_headers = [
        (k.lower().encode("latin-1"), v.encode("latin-1"))
        for k, v in (headers or {}).items()
    ]
    if body and not any(k == b"content-length" for k, _ in raw_headers):
        raw_headers.append((b"content-length", str(len(body)).encode("latin-1")))

    scope = {
        "type": "http",
        "asgi": {"version": "3.0"},
        "http_version": "1.1",
        "method": method.upper(),
        "scheme": "http",
        "path": path,
        "raw_path": path.encode("ascii"),
        "query_string": b"",
        "headers": raw_headers,
        "client": (client_ip, 50000),
        "server": ("testserver", 80),
    }

    sent = False
    done = asyncio.Event()
    status_code = 500
    resp_headers: dict[str, str] = {}
    chunks: list[bytes] = []

    async def receive():
        nonlocal sent
        if not sent:
            sent = True
            return {"type": "http.request", "body": body, "more_body": False}
        await done.wait()
        return {"type": "http.disconnect"}

    async def send(message):
        nonlocal status_code, resp_headers
        if message["type"] == "http.response.start":
            status_code = message["status"]
            resp_headers = {
                k.decode("latin-1").lower(): v.decode("latin-1")
                for k, v in message.get("headers", [])
            }
        elif message["type"] == "http.response.body":
            chunks.append(message.get("body", b""))
            if not message.get("more_body", False):
                done.set()

    await app(scope, receive, send)
    return status_code, resp_headers, b"".join(chunks)


class TestHttpSecurity(unittest.TestCase):
    def test_frontend_sirve_html_con_cabeceras_de_seguridad(self) -> None:
        status_code, headers, body = asyncio.run(_asgi_request(main.app, "GET", "/"))
        self.assertEqual(status_code, 200)
        self.assertIn("Farmacontrol", body.decode("utf-8"))
        self.assertEqual(headers.get("x-frame-options"), "DENY")
        self.assertEqual(headers.get("x-content-type-options"), "nosniff")
        self.assertIn("default-src 'self'", headers.get("content-security-policy", ""))
        self.assertIn("script-src 'self'", headers.get("content-security-policy", ""))

    def test_config_no_cachea_y_no_expone_clave(self) -> None:
        status_code, headers, body = asyncio.run(_asgi_request(main.app, "GET", "/api/config"))
        self.assertEqual(status_code, 200)
        self.assertEqual(headers.get("cache-control"), "no-store")
        data = json.loads(body.decode("utf-8"))
        self.assertEqual(list(data.keys()), ["requiresWriteKey"])

    def test_payload_mayor_a_32kb_es_rechazado_413(self) -> None:
        big_body = b"{" + b'"x":"' + (b"a" * 33000) + b'"}'
        status_code, _, _ = asyncio.run(
            _asgi_request(
                main.app,
                "POST",
                "/api/productos",
                headers={"content-type": "application/json"},
                body=big_body,
                client_ip="198.51.100.11",
            )
        )
        self.assertEqual(status_code, 413)

    def test_write_access_key_bloquea_sin_clave_y_permite_con_clave(self) -> None:
        custom_settings = Settings(
            database_url="",
            write_access_key="clave-super-secreta",
            allowed_origins=(),
            rate_limit_read_per_min=120,
            rate_limit_write_per_min=20,
            environment="production",
        )
        payload = json.dumps(
            {
                "nombre": "Ibuprofeno",
                "presentacion": "Caja 20",
                "precioventa": 50.0,
                "categoria_id": 1,
                "fabricante_id": 1,
                "tipo": "medicamento",
                "principioactivo": "Ibuprofeno",
            }
        ).encode("utf-8")

        class FakeCursor:
            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

            def execute(self, _sql, _params=None):
                return None

            def fetchone(self):
                return {
                    "id": 99,
                    "nombre": "Ibuprofeno",
                    "presentacion": "Caja 20",
                    "contenido": None,
                    "precioventa": 50.0,
                    "estado": "ACTIVO",
                    "categoria_id": 1,
                    "categoria_nombre": "Analgesia",
                    "fabricante_id": 1,
                    "fabricante_nombre": "Lab",
                    "tipo": "medicamento",
                    "principioactivo": "Ibuprofeno",
                    "concentracion": None,
                    "requierereceta": False,
                    "tipoproducto": None,
                    "unidadventa": None,
                    "existencias": 0,
                }

        class FakeConn:
            def cursor(self):
                return FakeCursor()

        @contextmanager
        def fake_get_connection():
            yield FakeConn()

        with patch("backend.security.settings", custom_settings), patch(
            "backend.main.get_connection", fake_get_connection
        ):
            status_no_key, _, _ = asyncio.run(
                _asgi_request(
                    main.app,
                    "POST",
                    "/api/productos",
                    headers={"content-type": "application/json"},
                    body=payload,
                    client_ip="198.51.100.12",
                )
            )
            self.assertEqual(status_no_key, 401)

            status_ok, _, resp_body = asyncio.run(
                _asgi_request(
                    main.app,
                    "POST",
                    "/api/productos",
                    headers={
                        "content-type": "application/json",
                        "x-access-key": "clave-super-secreta",
                    },
                    body=payload,
                    client_ip="198.51.100.12",
                )
            )
            self.assertEqual(status_ok, 201)
            self.assertEqual(json.loads(resp_body.decode("utf-8"))["id"], 99)


if __name__ == "__main__":
    unittest.main()
