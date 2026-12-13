"""Tes ringan: pastikan app.main bisa diimpor dan /openapi.json dapat dibuat.

Tes ini TIDAK menyentuh database dev; hanya memvalidasi bahwa FastAPI berhasil
mendaftarkan semua router tanpa error import-time.
"""

import asyncio

from httpx import ASGITransport, AsyncClient

from app.main import app

REQUIRED_PATHS = [
    "/api/auth/login",
    "/api/auth/register",
    "/api/auth/verify-otp",
    "/api/auth/resend-otp",
    "/api/auth/change-email/request",
    "/api/auth/change-email/verify",
]


def test_openapi_json_contains_required_paths() -> None:
    async def scenario() -> dict:
        transport = ASGITransport(app=app)

        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.get("/api/openapi.json")

        assert response.status_code == 200, response.text

        return response.json()

    schema = asyncio.run(scenario())
    paths = schema.get("paths", {})

    for path in REQUIRED_PATHS:
        assert path in paths, f"Path {path} tidak ditemukan di OpenAPI schema"
