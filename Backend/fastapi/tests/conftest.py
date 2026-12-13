"""Konfigurasi pytest untuk API FastAPI.

Seluruh tes memakai database PostgreSQL terpisah (`scholanexa_test`) yang
dibuat otomatis dari metadata SQLAlchemy dan menolak berjalan bila nama DB
tidak berakhiran `_test`. Email OTP di-mock agar tidak menghubungi Mailpit.
"""

import asyncio
import os
import re

import pytest
from sqlalchemy import text
from sqlalchemy.engine import URL, make_url
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy.pool import NullPool

from app.config import settings
from app.models import Base
from app.ratelimit import limiter


def resolve_test_database_url(raw_url: str | None = None) -> URL:
    """Bangun URL database test dan pastikan namanya berakhiran `_test`."""
    override = raw_url if raw_url is not None else os.environ.get("TEST_DATABASE_URL")
    url = (
        make_url(override)
        if override
        else make_url(settings.database_url).set(database="scholanexa_test")
    )

    if not url.database or not url.database.endswith("_test"):
        raise RuntimeError(
            f"Menolak menjalankan pytest pada database non-test: {url.database!r}"
        )

    if not re.fullmatch(r"[A-Za-z0-9_]+", url.database):
        raise RuntimeError(f"Nama database test tidak valid: {url.database!r}")

    return url


TEST_DATABASE_URL = resolve_test_database_url()


async def _init_test_database() -> None:
    admin_url = TEST_DATABASE_URL.set(database="postgres")
    admin_engine = create_async_engine(
        admin_url, isolation_level="AUTOCOMMIT", poolclass=NullPool
    )

    try:
        async with admin_engine.connect() as conn:
            exists = await conn.scalar(
                text("SELECT 1 FROM pg_database WHERE datname = :name"),
                {"name": TEST_DATABASE_URL.database},
            )

            if not exists:
                await conn.execute(
                    text(f'CREATE DATABASE "{TEST_DATABASE_URL.database}"')
                )
    finally:
        await admin_engine.dispose()

    test_engine = create_async_engine(TEST_DATABASE_URL, poolclass=NullPool)

    try:
        async with test_engine.begin() as conn:
            await conn.run_sync(Base.metadata.drop_all)
            await conn.run_sync(Base.metadata.create_all)
    finally:
        await test_engine.dispose()


@pytest.fixture(scope="session", autouse=True)
def ensure_test_database() -> None:
    """Buat database `*_test` dan seluruh tabel dari metadata SQLAlchemy."""
    asyncio.run(_init_test_database())


@pytest.fixture(autouse=True)
def reset_rate_limiter() -> None:
    """Pembatas laju bersifat in-memory; reset agar test tidak saling memblokir."""
    limiter.reset()
    yield
    limiter.reset()


@pytest.fixture(autouse=True)
def sent_otp_emails(monkeypatch: pytest.MonkeyPatch) -> list[dict[str, str]]:
    """Mock pengiriman email OTP agar test tidak menghubungi Mailpit/SMTP."""
    sent: list[dict[str, str]] = []

    async def fake_send_otp_email(
        to_email: str, name: str, code: str, **_: object
    ) -> None:
        sent.append({"to": to_email, "name": name, "code": code})

    monkeypatch.setattr("app.auth_register.send_otp_email", fake_send_otp_email)

    return sent
