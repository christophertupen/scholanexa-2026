"""Test endpoint GraphQL (/api/graphql) berdampingan dengan REST."""

import asyncio
from contextlib import asynccontextmanager

import jwt
import strawberry
from httpx import ASGITransport, AsyncClient
from sqlalchemy import text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from strawberry.extensions import QueryDepthLimiter

from app.config import settings
from app.database import get_db
from app.gql.schema import MAX_QUERY_DEPTH
from app.main import app
from app.models import Base, User
from app.security import create_api_session, issue_access_token, password_hasher
from app.utils import now_local
from tests.conftest import TEST_DATABASE_URL


@strawberry.type
class _DepthNode:
    value: str = "ok"

    @strawberry.field
    def child(self) -> "_DepthNode":
        return _DepthNode()


@strawberry.type
class _NestedQuery:
    @strawberry.field
    def root(self) -> _DepthNode:
        return _DepthNode()

PASSWORD = "password"
ME_QUERY = "{ me { id name email role } }"


@asynccontextmanager
async def gql_app_context():
    """Siapkan koneksi `scholanexa_test` + client HTTP bersih untuk satu tes GraphQL."""
    engine = create_async_engine(TEST_DATABASE_URL, poolclass=NullPool)
    session_factory = async_sessionmaker(engine, expire_on_commit=False)

    table_names = ", ".join(
        f'"{table.name}"' for table in reversed(Base.metadata.sorted_tables)
    )
    async with engine.begin() as conn:
        await conn.execute(
            text(f"TRUNCATE TABLE {table_names} RESTART IDENTITY CASCADE")
        )

    async def override_get_db():
        async with session_factory() as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db

    try:
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            yield client, session_factory
    finally:
        app.dependency_overrides.clear()
        await engine.dispose()


async def create_user(
    session_factory,
    *,
    name: str = "Pengguna Test",
    email: str,
    role: str = "guru",
    is_active: bool = True,
    email_verified: bool = True,
) -> int:
    async with session_factory() as session:
        now = now_local()
        user = User(
            name=name,
            email=email,
            password=password_hasher.hash(PASSWORD),
            role=role,
            is_active=is_active,
            email_verified_at=now if email_verified else None,
            created_at=now,
            updated_at=now,
        )
        session.add(user)
        await session.commit()
        await session.refresh(user)
        return user.id


async def issue_session_token(session_factory, user_id: int) -> str:
    """Buat ApiSession + JWT langsung di DB (berguna untuk role admin/akademik)."""
    async with session_factory() as session:
        user = await session.get(User, user_id)
        assert user is not None
        issued = issue_access_token(user)
        await create_api_session(session, user, issued, device_name="pytest")
        await session.commit()
        return issued.token


async def login(client: AsyncClient, email: str, password: str = PASSWORD) -> str:
    response = await client.post(
        "/api/auth/login",
        json={"email": email, "password": password},
    )
    assert response.status_code == 200, response.text
    return response.json()["access_token"]


async def gql_post(
    client: AsyncClient, query: str, token: str | None = None
) -> tuple[int, dict]:
    headers = {"Authorization": f"Bearer {token}"} if token else {}
    response = await client.post("/api/graphql", json={"query": query}, headers=headers)
    return response.status_code, response.json()


def test_graphql_ping_tanpa_token() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, _):
            status, body = await gql_post(client, "{ ping }")
            assert status == 200
            assert body == {"data": {"ping": "pong"}}

    asyncio.run(scenario())


def test_graphql_ide_default_nonaktif() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, _):
            response = await client.get(
                "/api/graphql", headers={"Accept": "text/html"}
            )
            assert response.status_code == 404

    asyncio.run(scenario())


def test_graphql_me_tanpa_token_unauthenticated() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, _):
            status, body = await gql_post(client, ME_QUERY)
            assert status == 200
            assert body.get("errors")
            assert body["errors"][0]["extensions"]["code"] == "UNAUTHENTICATED"

            legacy = jwt.encode(
                {"sub": "1"},
                settings.jwt_secret,
                algorithm=settings.jwt_algorithm,
            )
            status_legacy, body_legacy = await gql_post(client, ME_QUERY, token=legacy)
            assert status_legacy == 200
            assert body_legacy["errors"][0]["extensions"]["code"] == "UNAUTHENTICATED"

    asyncio.run(scenario())


def test_graphql_me_dengan_token_guru_berhasil() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, session_factory):
            guru_id = await create_user(
                session_factory,
                name="Guru Satu",
                email="guru.gql@scholanexa.test",
                role="guru",
            )
            siswa_id = await create_user(
                session_factory,
                name="Siswa Satu",
                email="siswa.gql@scholanexa.test",
                role="siswa",
            )
            ortu_id = await create_user(
                session_factory,
                name="Ortu Satu",
                email="ortu.gql@scholanexa.test",
                role="orang_tua",
            )

            for uid, email, name, role in (
                (guru_id, "guru.gql@scholanexa.test", "Guru Satu", "guru"),
                (siswa_id, "siswa.gql@scholanexa.test", "Siswa Satu", "siswa"),
                (ortu_id, "ortu.gql@scholanexa.test", "Ortu Satu", "orang_tua"),
            ):
                token = await login(client, email)
                status, body = await gql_post(client, ME_QUERY, token=token)
                assert status == 200
                assert "errors" not in body, body
                assert body["data"]["me"] == {
                    "id": uid,
                    "name": name,
                    "email": email,
                    "role": role,
                }

    asyncio.run(scenario())


def test_graphql_token_setelah_logout_ditolak() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="logout.gql@scholanexa.test",
                role="guru",
            )
            token = await login(client, "logout.gql@scholanexa.test")

            status_ok, body_ok = await gql_post(client, ME_QUERY, token=token)
            assert status_ok == 200
            assert "errors" not in body_ok

            res_logout = await client.post(
                "/api/auth/logout",
                headers={"Authorization": f"Bearer {token}"},
            )
            assert res_logout.status_code == 200

            status_after, body_after = await gql_post(client, ME_QUERY, token=token)
            assert status_after == 200
            assert body_after.get("errors")
            assert body_after["errors"][0]["extensions"]["code"] == "UNAUTHENTICATED"

    asyncio.run(scenario())


def test_graphql_akun_nonaktif_ditolak() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, session_factory):
            user_id = await create_user(
                session_factory,
                email="nonaktif.gql@scholanexa.test",
                role="guru",
            )
            token = await login(client, "nonaktif.gql@scholanexa.test")

            status_ok, body_ok = await gql_post(client, ME_QUERY, token=token)
            assert status_ok == 200
            assert "errors" not in body_ok

            async with session_factory() as session:
                user = await session.get(User, user_id)
                assert user is not None
                user.is_active = False
                await session.commit()

            status_denied, body_denied = await gql_post(client, ME_QUERY, token=token)
            assert status_denied == 200
            assert body_denied.get("errors")
            assert body_denied["errors"][0]["message"] == "Akun tidak aktif."
            assert body_denied["errors"][0]["extensions"]["code"] == "FORBIDDEN"

    asyncio.run(scenario())


def test_graphql_kueri_lebih_dalam_dari_batas_ditolak() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, _):
            deep_query = "{ ping { a { b { c { d { e { f { g { h { i } } } } } } } } } }"
            status, body = await gql_post(client, deep_query)
            assert status == 200
            assert body.get("errors")
            messages = [err["message"] for err in body["errors"]]
            assert any(
                f"exceeds maximum operation depth of {MAX_QUERY_DEPTH}" in msg
                for msg in messages
            )

        # Verifikasi pula batas persis 8 diterima vs 9 ditolak pada tipe bersarang valid.
        nested_schema = strawberry.Schema(
            query=_NestedQuery,
            extensions=[lambda: QueryDepthLimiter(max_depth=MAX_QUERY_DEPTH)],
        )

        # Kedalaman 8 (maksimum yang diizinkan): root -> child x7 -> value
        ok_res = await nested_schema.execute(
            "{ root { child { child { child { child { child { child { child { value } } } } } } } } }"
        )
        assert ok_res.errors is None

        # Kedalaman 9 (melebihi batas 8): root -> child x8 -> value
        too_deep_res = await nested_schema.execute(
            "{ root { child { child { child { child { child { child { child { child { value } } } } } } } } } }"
        )
        assert too_deep_res.errors is not None
        assert any(
            f"exceeds maximum operation depth of {MAX_QUERY_DEPTH}" in err.message
            for err in too_deep_res.errors
        )

    asyncio.run(scenario())


def test_graphql_admin_dan_akademik_ditolak() -> None:
    async def scenario() -> None:
        async with gql_app_context() as (client, session_factory):
            admin_id = await create_user(
                session_factory,
                name="Admin Web",
                email="admin.gql@scholanexa.test",
                role="admin",
            )
            akademik_id = await create_user(
                session_factory,
                name="Akademik Web",
                email="akademik.gql@scholanexa.test",
                role="akademik",
            )
            guru_id = await create_user(
                session_factory,
                name="Guru Berubah",
                email="berubah.gql@scholanexa.test",
                role="guru",
            )

            for uid in (admin_id, akademik_id):
                token = await issue_session_token(session_factory, uid)
                status, body = await gql_post(client, ME_QUERY, token=token)
                assert status == 200
                assert body.get("errors")
                assert body["errors"][0]["extensions"]["code"] == "FORBIDDEN"

            # Perubahan role menjadi admin di DB langsung ditolak tanpa login ulang.
            guru_token = await login(client, "berubah.gql@scholanexa.test")
            async with session_factory() as session:
                user = await session.get(User, guru_id)
                assert user is not None
                user.role = "admin"
                await session.commit()

            status_changed, body_changed = await gql_post(
                client, ME_QUERY, token=guru_token
            )
            assert status_changed == 200
            assert body_changed.get("errors")
            assert body_changed["errors"][0]["extensions"]["code"] == "FORBIDDEN"

    asyncio.run(scenario())
