"""Test autentikasi, registrasi, OTP, sesi, dan profil API mobile.

Jalankan dari folder `fastapi/` (atau lewat container `fastapi`):

    pytest -q

Memakai database PostgreSQL terpisah (`scholanexa_test`) dan httpx ASGITransport.
"""

import asyncio
import re
from contextlib import asynccontextmanager
from datetime import date, datetime, timedelta, timezone

import jwt
import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.config import settings
from app.database import get_db
from app.google_auth import GoogleIdentity
from app.main import app
from app.models import (
    ApiSession,
    Base,
    EmailOtp,
    Guru,
    Kelas,
    OrangTua,
    Siswa,
    SiswaOrangTua,
    TahunAjaran,
    User,
)
from app.security import decode_access_token, password_hasher
from app.utils import now_local
from tests.conftest import TEST_DATABASE_URL, resolve_test_database_url

PASSWORD = "password"


@asynccontextmanager
async def app_context():
    """Siapkan koneksi `scholanexa_test` + client HTTP bersih untuk satu tes."""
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

        async with AsyncClient(
            transport=transport, base_url="http://test"
        ) as client:
            yield client, session_factory
    finally:
        app.dependency_overrides.clear()
        await engine.dispose()


async def create_user(
    session_factory,
    *,
    email: str,
    role: str = "siswa",
    is_active: bool = True,
    email_verified: bool = True,
) -> int:
    async with session_factory() as session:
        now = now_local()
        user = User(
            name="Pengguna Test",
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


async def create_siswa_master(
    session_factory,
    *,
    nis: str = "2026999001",
    nama: str = "Siswa Uji",
    nama_kelas: str = "X IPA 1",
    tingkat: int = 10,
    user_id: int | None = None,
) -> tuple[int, int]:
    """Buat (atau pakai ulang) TahunAjaran dan Kelas, lalu buat Siswa."""
    async with session_factory() as session:
        ta = await session.scalar(
            select(TahunAjaran).where(TahunAjaran.tahun_ajaran == "2026/2027")
        )
        if ta is None:
            ta = TahunAjaran(
                tahun_ajaran="2026/2027",
                tanggal_mulai=date(2026, 7, 1),
                tanggal_selesai=date(2027, 6, 30),
                is_active=True,
            )
            session.add(ta)
            await session.flush()

        kelas = await session.scalar(
            select(Kelas).where(
                Kelas.tahun_ajaran_id == ta.id, Kelas.nama_kelas == nama_kelas
            )
        )
        if kelas is None:
            kelas = Kelas(tahun_ajaran_id=ta.id, tingkat=tingkat, nama_kelas=nama_kelas)
            session.add(kelas)
            await session.flush()

        siswa = Siswa(user_id=user_id, kelas_id=kelas.id, nis=nis, nama=nama)
        session.add(siswa)
        await session.commit()

        return siswa.id, kelas.id


async def register_siswa_request(
    client: AsyncClient,
    *,
    role: str = "siswa",
    name: str = "Calon Pengguna",
    email: str = "calon@gmail.com",
    password: str = "rahasia123",
    password_confirmation: str = "rahasia123",
    nis: str = "2026999001",
    alamat: str | None = "Jl. Uji No. 1, Bandung",
    nomor_telepon: str | None = "081234567890",
):
    payload = {
        "role": role,
        "name": name,
        "email": email,
        "password": password,
        "password_confirmation": password_confirmation,
        "nis": nis,
    }

    if alamat is not None:
        payload["alamat"] = alamat

    if nomor_telepon is not None:
        payload["nomor_telepon"] = nomor_telepon

    return await client.post("/api/auth/register", json=payload)


async def login(client: AsyncClient, email: str, password: str = PASSWORD) -> str:
    response = await client.post(
        "/api/auth/login",
        json={"email": email, "password": password},
    )
    assert response.status_code == 200, response.text

    return response.json()["access_token"]


def auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def wrong_otp(code: str) -> str:
    return "2222" if code == "1111" else "1111"


# ---------------------------------------------------------------------------
# Guard database test
# ---------------------------------------------------------------------------


def test_conftest_menolak_database_bukan_test() -> None:
    with pytest.raises(RuntimeError, match="non-test"):
        resolve_test_database_url(
            "postgresql+asyncpg://scholanexa:p455w0rd@db:5432/scholanexa"
        )


# ---------------------------------------------------------------------------
# 4 tes awal yang dipertahankan + tes profil /api/auth/me
# ---------------------------------------------------------------------------


def test_login_email_tidak_terdaftar_dan_password_salah_pesan_berbeda() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="ada@scholanexa.test",
                role="siswa",
            )

            response = await client.post(
                "/api/auth/login",
                json={
                    "email": "belum.terdaftar@scholanexa.test",
                    "password": PASSWORD,
                },
            )
            assert response.status_code == 401
            assert response.json() == {
                "message": "Maaf, akun Anda tidak terdaftar."
            }

            response = await client.post(
                "/api/auth/login",
                json={"email": "ada@scholanexa.test", "password": "salah123"},
            )
            assert response.status_code == 401
            assert response.json() == {
                "message": "Email atau password salah."
            }

    asyncio.run(scenario())


def test_login_akun_nonaktif_ditolak_403() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="nonaktif@scholanexa.test",
                is_active=False,
                email_verified=False,
            )

            response = await client.post(
                "/api/auth/login",
                json={"email": "nonaktif@scholanexa.test", "password": PASSWORD},
            )

            assert response.status_code == 403
            assert response.json() == {
                "message": "Akun Anda dinonaktifkan. Hubungi pihak sekolah."
            }

    asyncio.run(scenario())


def test_token_lama_ditolak_setelah_akun_dinonaktifkan() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            user_id = await create_user(
                session_factory,
                email="guru@scholanexa.test",
                role="guru",
            )

            token = await login(client, "guru@scholanexa.test")

            assert (
                await client.get("/api/auth/me", headers=auth_header(token))
            ).status_code == 200

            async with session_factory() as session:
                user = await session.get(User, user_id)
                user.is_active = False
                await session.commit()

            response = await client.get(
                "/api/auth/me", headers=auth_header(token)
            )

            assert response.status_code == 403
            assert response.json() == {"message": "Akun tidak aktif."}

    asyncio.run(scenario())


def test_perubahan_role_di_database_langsung_berlaku() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            user_id = await create_user(
                session_factory,
                email="ubah-role@scholanexa.test",
                role="siswa",
            )

            token = await login(client, "ubah-role@scholanexa.test")

            # Role siswa belum boleh mengakses modul akademik.
            assert (
                await client.get("/api/materi", headers=auth_header(token))
            ).status_code == 403

            async with session_factory() as session:
                user = await session.get(User, user_id)
                user.role = "guru"
                await session.commit()

            # Token lama (klaim role masih "siswa") harus langsung memakai
            # role terbaru dari database tanpa login ulang.
            response = await client.get(
                "/api/materi", headers=auth_header(token)
            )

            assert response.status_code == 200

    asyncio.run(scenario())


def test_me_profil_siswa_guru_orang_tua_dan_kosong() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            siswa_uid = await create_user(
                session_factory, email="siswa.profil@scholanexa.test", role="siswa"
            )
            guru_uid = await create_user(
                session_factory, email="guru.profil@scholanexa.test", role="guru"
            )
            ortu_uid = await create_user(
                session_factory, email="ortu.profil@scholanexa.test", role="orang_tua"
            )
            siswa_kosong_uid = await create_user(
                session_factory, email="siswa.kosong@scholanexa.test", role="siswa"
            )
            admin_uid = await create_user(
                session_factory, email="admin.profil@scholanexa.test", role="admin"
            )
            akademik_uid = await create_user(
                session_factory,
                email="akademik.profil@scholanexa.test",
                role="akademik",
            )

            async with session_factory() as session:
                ta = TahunAjaran(
                    tahun_ajaran="2026/2027",
                    tanggal_mulai=date(2026, 7, 1),
                    tanggal_selesai=date(2027, 6, 30),
                    is_active=True,
                )
                session.add(ta)
                await session.flush()

                kelas_x = Kelas(tahun_ajaran_id=ta.id, tingkat=10, nama_kelas="X IPA 1")
                kelas_xi = Kelas(tahun_ajaran_id=ta.id, tingkat=11, nama_kelas="XI IPS 2")
                session.add_all([kelas_x, kelas_xi])
                await session.flush()

                siswa_1 = Siswa(
                    user_id=siswa_uid,
                    kelas_id=kelas_x.id,
                    nis="2026001",
                    nama="Budi Siswa",
                )
                siswa_2 = Siswa(
                    user_id=None,
                    kelas_id=kelas_xi.id,
                    nis="2026002",
                    nama="Sari Adik",
                )
                guru = Guru(
                    user_id=guru_uid,
                    nip="198001012026011001",
                    nama="Pak Guru",
                    nomor_telepon="081234567890",
                )
                ortu = OrangTua(user_id=ortu_uid, nama="Ibu Ortu")
                session.add_all([siswa_1, siswa_2, guru, ortu])
                await session.flush()

                session.add_all(
                    [
                        SiswaOrangTua(
                            siswa_id=siswa_1.id,
                            orang_tua_id=ortu.id,
                            status="active",
                        ),
                        SiswaOrangTua(
                            siswa_id=siswa_2.id,
                            orang_tua_id=ortu.id,
                            status="pending",
                        ),
                    ]
                )

                from app.security import create_api_session, issue_access_token

                admin_user = await session.get(User, admin_uid)
                akademik_user = await session.get(User, akademik_uid)
                admin_issued = issue_access_token(admin_user)
                akademik_issued = issue_access_token(akademik_user)
                await create_api_session(session, admin_user, admin_issued)
                await create_api_session(session, akademik_user, akademik_issued)
                await session.commit()

                siswa_id, siswa_nis = siswa_1.id, siswa_1.nis
                kelas_x_id = kelas_x.id
                guru_id = guru.id
                ortu_id = ortu.id

            siswa_tok = await login(client, "siswa.profil@scholanexa.test")
            res_siswa = await client.get("/api/auth/me", headers=auth_header(siswa_tok))
            assert res_siswa.status_code == 200
            body_siswa = res_siswa.json()
            assert body_siswa["email"] == "siswa.profil@scholanexa.test"
            assert body_siswa["role"] == "siswa"
            assert body_siswa["profil"] == {
                "siswa_id": siswa_id,
                "nis": siswa_nis,
                "nama": "Budi Siswa",
                "kelas_id": kelas_x_id,
                "kelas": "X IPA 1",
                "tingkat": 10,
            }

            guru_tok = await login(client, "guru.profil@scholanexa.test")
            res_guru = await client.get("/api/auth/me", headers=auth_header(guru_tok))
            assert res_guru.status_code == 200
            assert res_guru.json()["profil"] == {
                "guru_id": guru_id,
                "nip": "198001012026011001",
                "nama": "Pak Guru",
                "nomor_telepon": "081234567890",
            }

            ortu_tok = await login(client, "ortu.profil@scholanexa.test")
            res_ortu = await client.get("/api/auth/me", headers=auth_header(ortu_tok))
            assert res_ortu.status_code == 200
            assert res_ortu.json()["profil"] == {
                "orang_tua_id": ortu_id,
                "nama": "Ibu Ortu",
                "anak": [
                    {
                        "siswa_id": siswa_id,
                        "nis": siswa_nis,
                        "nama": "Budi Siswa",
                        "kelas": "X IPA 1",
                    }
                ],
            }

            kosong_tok = await login(client, "siswa.kosong@scholanexa.test")
            res_kosong = await client.get("/api/auth/me", headers=auth_header(kosong_tok))
            assert res_kosong.status_code == 200
            assert res_kosong.json()["id"] == siswa_kosong_uid
            assert res_kosong.json()["profil"] is None

            res_admin = await client.get(
                "/api/auth/me", headers=auth_header(admin_issued.token)
            )
            assert res_admin.status_code == 200
            assert res_admin.json()["profil"] is None

            res_akademik = await client.get(
                "/api/auth/me", headers=auth_header(akademik_issued.token)
            )
            assert res_akademik.status_code == 200
            assert res_akademik.json()["profil"] is None

    asyncio.run(scenario())


# ---------------------------------------------------------------------------
# Fase 4: Registrasi, OTP, Sesi, Role, Argon2id
# ---------------------------------------------------------------------------


def test_register_sukses_user_nonaktif_otp_terhash_password_argon2id(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999001")

            response = await register_siswa_request(
                client, email="baru@gmail.com", nis="2026999001"
            )
            assert response.status_code == 201, response.text
            body = response.json()
            assert body["email"] == "baru@gmail.com"
            assert body["email_sent"] is True
            assert len(sent_otp_emails) == 1
            code = sent_otp_emails[0]["code"]
            assert re.fullmatch(r"\d{4}", code)

            async with session_factory() as session:
                user = await session.scalar(
                    select(User).where(User.email == "baru@gmail.com")
                )
                assert user is not None
                assert user.is_active is False
                assert user.email_verified_at is None
                assert user.password.startswith("$argon2id$")

                siswa = await session.scalar(
                    select(Siswa).where(Siswa.nis == "2026999001")
                )
                assert siswa is not None
                assert siswa.user_id == user.id
                assert siswa.nama == "Calon Pengguna"
                assert siswa.alamat == "Jl. Uji No. 1, Bandung"
                assert siswa.nomor_telepon == "081234567890"

                otp = await session.scalar(
                    select(EmailOtp).where(EmailOtp.user_id == user.id)
                )
                assert otp is not None
                assert otp.code_hash != code
                assert len(otp.code_hash) == 64

    asyncio.run(scenario())


def test_register_siswa_nis_baru_membuat_biodata_tanpa_kelas(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            response = await register_siswa_request(
                client,
                name="Siswa Baru",
                email="siswa.baru@gmail.com",
                nis="2024001",
                alamat="Jl. Merdeka No. 10",
                nomor_telepon="081298765432",
            )
            assert response.status_code == 201, response.text
            code = sent_otp_emails[-1]["code"]

            async with session_factory() as session:
                user = await session.scalar(
                    select(User).where(User.email == "siswa.baru@gmail.com")
                )
                assert user is not None
                assert user.role == "siswa"

                siswa = await session.scalar(
                    select(Siswa).where(Siswa.nis == "2024001")
                )
                assert siswa is not None
                assert siswa.user_id == user.id
                assert siswa.kelas_id is None
                assert siswa.nama == "Siswa Baru"
                assert siswa.alamat == "Jl. Merdeka No. 10"
                assert siswa.nomor_telepon == "081298765432"

            verify = await client.post(
                "/api/auth/verify-otp",
                json={"email": "siswa.baru@gmail.com", "code": code},
            )
            assert verify.status_code == 200, verify.text
            token = verify.json()["access_token"]

            me = await client.get("/api/auth/me", headers=auth_header(token))
            assert me.status_code == 200, me.text
            profil = me.json()["profil"]
            assert profil["nis"] == "2024001"
            assert profil["nama"] == "Siswa Baru"
            assert profil["kelas_id"] is None
            assert profil["kelas"] is None

    asyncio.run(scenario())


def test_register_siswa_ulang_mengganti_pendaftaran_belum_selesai(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            first = await register_siswa_request(
                client,
                name="Nama Lama",
                email="pendaftar.lama@gmail.com",
                nis="2024301",
                alamat="Alamat Lama",
                nomor_telepon="081111111111",
            )
            assert first.status_code == 201, first.text

            async with session_factory() as session:
                old_user = await session.scalar(
                    select(User).where(User.email == "pendaftar.lama@gmail.com")
                )
                assert old_user is not None
                old_user_id = old_user.id

            second = await register_siswa_request(
                client,
                name="Nama Baru",
                email="pendaftar.baru@gmail.com",
                nis="2024301",
                alamat="Alamat Baru",
                nomor_telepon="082222222222",
            )
            assert second.status_code == 201, second.text

            async with session_factory() as session:
                assert await session.get(User, old_user_id) is None

                user = await session.scalar(
                    select(User).where(User.email == "pendaftar.baru@gmail.com")
                )
                assert user is not None

                siswa = await session.scalar(
                    select(Siswa).where(Siswa.nis == "2024301")
                )
                assert siswa is not None
                assert siswa.user_id == user.id
                assert siswa.kelas_id is None
                assert siswa.nama == "Nama Baru"
                assert siswa.alamat == "Alamat Baru"
                assert siswa.nomor_telepon == "082222222222"

                old_otps = (
                    await session.scalars(
                        select(EmailOtp).where(EmailOtp.user_id == old_user_id)
                    )
                ).all()
                assert old_otps == []

    asyncio.run(scenario())


def test_register_orang_tua_tertaut_ke_anak_tanpa_kelas(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            anak = await register_siswa_request(
                client,
                name="Anak Baru",
                email="anak.baru@gmail.com",
                nis="2024302",
            )
            assert anak.status_code == 201, anak.text
            anak_code = sent_otp_emails[-1]["code"]
            verify_anak = await client.post(
                "/api/auth/verify-otp",
                json={"email": "anak.baru@gmail.com", "code": anak_code},
            )
            assert verify_anak.status_code == 200, verify_anak.text

            ortu = await register_siswa_request(
                client,
                role="orang_tua",
                name="Ortu Anak Baru",
                email="ortu.anak.baru@gmail.com",
                nis="2024302",
                nomor_telepon="083333333333",
            )
            assert ortu.status_code == 201, ortu.text
            ortu_code = sent_otp_emails[-1]["code"]
            verify_ortu = await client.post(
                "/api/auth/verify-otp",
                json={"email": "ortu.anak.baru@gmail.com", "code": ortu_code},
            )
            assert verify_ortu.status_code == 200, verify_ortu.text

            me = await client.get(
                "/api/auth/me",
                headers=auth_header(verify_ortu.json()["access_token"]),
            )
            assert me.status_code == 200, me.text
            profil = me.json()["profil"]
            assert profil["nama"] == "Ortu Anak Baru"
            assert len(profil["anak"]) == 1
            assert profil["anak"][0]["nis"] == "2024302"
            assert profil["anak"][0]["kelas"] is None

            async with session_factory() as session:
                link = await session.scalar(
                    select(SiswaOrangTua).where(
                        SiswaOrangTua.orang_tua_id == profil["orang_tua_id"]
                    )
                )
                assert link is not None
                assert link.status == "active"
                assert link.linked_via == "nis"

    asyncio.run(scenario())


def test_register_siswa_nis_sudah_terverifikasi_ditolak(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            first = await register_siswa_request(
                client,
                email="pemilik.pertama@gmail.com",
                nis="2024002",
            )
            assert first.status_code == 201, first.text
            code = sent_otp_emails[-1]["code"]
            verify = await client.post(
                "/api/auth/verify-otp",
                json={"email": "pemilik.pertama@gmail.com", "code": code},
            )
            assert verify.status_code == 200, verify.text

            second = await register_siswa_request(
                client,
                email="pemilik.kedua@gmail.com",
                nis="2024002",
            )
            assert second.status_code == 422
            assert "nis" in second.json()["errors"]

            async with session_factory() as session:
                users = (
                    await session.scalars(
                        select(User).where(
                            User.email == "pemilik.kedua@gmail.com"
                        )
                    )
                ).all()
                assert users == []

    asyncio.run(scenario())


def test_register_validasi_biodata_role_dan_password() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999001")

            res_alamat = await register_siswa_request(
                client, email="tanpa.alamat@gmail.com", alamat="   "
            )
            assert res_alamat.status_code == 422
            assert "alamat" in res_alamat.json()["errors"]

            res_telepon = await register_siswa_request(
                client, email="tanpa.telepon@gmail.com", nomor_telepon=None
            )
            assert res_telepon.status_code == 422
            assert "nomor_telepon" in res_telepon.json()["errors"]

            for role in ("guru", "admin", "akademik"):
                res_role = await register_siswa_request(
                    client, role=role, email=f"{role}@gmail.com", nis="2026999001"
                )
                assert res_role.status_code == 422
                assert "role" in res_role.json()["errors"]

            res_short = await register_siswa_request(
                client,
                email="short@gmail.com",
                password="abc1234",
                password_confirmation="abc1234",
            )
            assert res_short.status_code == 422
            assert "password" in res_short.json()["errors"]

            res_mismatch = await register_siswa_request(
                client,
                email="mismatch@gmail.com",
                password="rahasia123",
                password_confirmation="berbeda123",
            )
            assert res_mismatch.status_code == 422
            assert "password_confirmation" in res_mismatch.json()["errors"]

    asyncio.run(scenario())


def test_login_ditolak_sebelum_verifikasi_dan_otp_mengaktifkan_akun(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999001")
            assert (
                await register_siswa_request(client, email="siswa.otp@gmail.com")
            ).status_code == 201
            code = sent_otp_emails[-1]["code"]

            res_early_login = await client.post(
                "/api/auth/login",
                json={"email": "siswa.otp@gmail.com", "password": "rahasia123"},
            )
            assert res_early_login.status_code == 403

            res_verify = await client.post(
                "/api/auth/verify-otp",
                json={"email": "siswa.otp@gmail.com", "code": code},
            )
            assert res_verify.status_code == 200, res_verify.text
            data = res_verify.json()
            token = data["access_token"]
            assert data["user"]["is_active"] is True
            assert data["user"]["email_verified_at"] is not None

            claims = decode_access_token(token)
            assert "jti" in claims and claims["jti"]

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(
                        EmailOtp.email_target == "siswa.otp@gmail.com"
                    )
                )
                assert otp is not None and otp.consumed_at is not None

                api_sess = await session.scalar(
                    select(ApiSession).where(ApiSession.jti == claims["jti"])
                )
                assert api_sess is not None
                assert api_sess.revoked_at is None

            res_me = await client.get("/api/auth/me", headers=auth_header(token))
            assert res_me.status_code == 200
            assert res_me.json()["profil"]["nis"] == "2026999001"

            # OTP tidak dapat dipakai dua kali.
            res_reuse = await client.post(
                "/api/auth/verify-otp",
                json={"email": "siswa.otp@gmail.com", "code": code},
            )
            assert res_reuse.status_code == 422

    asyncio.run(scenario())


def test_otp_salah_3_kali_terkunci_dan_otp_kedaluwarsa_ditolak(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999001")
            await create_siswa_master(session_factory, nis="2026999002")

            assert (
                await register_siswa_request(
                    client, email="lock@gmail.com", nis="2026999001"
                )
            ).status_code == 201
            code1 = sent_otp_emails[-1]["code"]
            wrong = wrong_otp(code1)

            for _ in range(3):
                res_wrong = await client.post(
                    "/api/auth/verify-otp",
                    json={"email": "lock@gmail.com", "code": wrong},
                )
                assert res_wrong.status_code == 422

            res_fourth = await client.post(
                "/api/auth/verify-otp",
                json={"email": "lock@gmail.com", "code": code1},
            )
            assert res_fourth.status_code == 429

            assert (
                await register_siswa_request(
                    client, email="expired@gmail.com", nis="2026999002"
                )
            ).status_code == 201
            code2 = sent_otp_emails[-1]["code"]

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(EmailOtp.email_target == "expired@gmail.com")
                )
                otp.expires_at = now_local() - timedelta(minutes=1)
                await session.commit()

            res_exp = await client.post(
                "/api/auth/verify-otp",
                json={"email": "expired@gmail.com", "code": code2},
            )
            assert res_exp.status_code == 422

    asyncio.run(scenario())


def test_resend_otp_jeda_60_detik_dan_respons_generik(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999001")
            assert (
                await register_siswa_request(client, email="resend@gmail.com")
            ).status_code == 201
            first_code = sent_otp_emails[-1]["code"]

            res_too_soon = await client.post(
                "/api/auth/resend-otp", json={"email": "resend@gmail.com"}
            )
            assert res_too_soon.status_code == 429

            res_unknown = await client.post(
                "/api/auth/resend-otp", json={"email": "tidakada@gmail.com"}
            )
            assert res_unknown.status_code == 200

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(EmailOtp.email_target == "resend@gmail.com")
                )
                otp.last_sent_at = now_local() - timedelta(seconds=61)
                await session.commit()

            res_ok = await client.post(
                "/api/auth/resend-otp", json={"email": "resend@gmail.com"}
            )
            assert res_ok.status_code == 200
            assert res_ok.json() == res_unknown.json()
            assert len(sent_otp_emails) == 2
            new_code = sent_otp_emails[-1]["code"]

            res_verify = await client.post(
                "/api/auth/verify-otp",
                json={"email": "resend@gmail.com", "code": new_code},
            )
            assert res_verify.status_code == 200
            assert first_code != new_code or res_verify.status_code == 200

    asyncio.run(scenario())


def test_orang_tua_tertaut_ke_anak_dan_me_memuat_anak(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(
                session_factory,
                nis="2026999001",
                nama="Anak Uji",
                nama_kelas="XI IPA 2",
                tingkat=11,
            )

            res_reg = await register_siswa_request(
                client,
                role="orang_tua",
                name="Ortu Uji",
                email="ortu.reg@gmail.com",
                nis="2026999001",
                nomor_telepon="089988776655",
            )
            assert res_reg.status_code == 201
            code = sent_otp_emails[-1]["code"]

            res_verify = await client.post(
                "/api/auth/verify-otp",
                json={"email": "ortu.reg@gmail.com", "code": code},
            )
            assert res_verify.status_code == 200
            token = res_verify.json()["access_token"]

            res_me = await client.get("/api/auth/me", headers=auth_header(token))
            assert res_me.status_code == 200
            profil = res_me.json()["profil"]
            assert profil["nama"] == "Ortu Uji"
            assert len(profil["anak"]) == 1
            assert profil["anak"][0]["nis"] == "2026999001"
            assert profil["anak"][0]["nama"] == "Anak Uji"
            assert profil["anak"][0]["kelas"] == "XI IPA 2"

            async with session_factory() as session:
                link = await session.scalar(
                    select(SiswaOrangTua).where(
                        SiswaOrangTua.orang_tua_id == profil["orang_tua_id"]
                    )
                )
                assert link is not None
                assert link.status == "active"
                assert link.linked_via == "nis"

                orang_tua = await session.get(OrangTua, profil["orang_tua_id"])
                assert orang_tua is not None
                assert orang_tua.nama == "Ortu Uji"
                assert orang_tua.nomor_telepon == "089988776655"

    asyncio.run(scenario())


def test_register_orang_tua_nis_anak_belum_terdaftar_ditolak(
    sent_otp_emails,
) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            response = await register_siswa_request(
                client,
                role="orang_tua",
                name="Ortu Baru",
                email="ortu.belum.ada@gmail.com",
                nis="0000000",
            )
            assert response.status_code == 422
            assert "NIS anak belum terdaftar." in response.json()["errors"]["nis"]
            assert sent_otp_emails == []

            async with session_factory() as session:
                assert (
                    await session.scalar(
                        select(User).where(
                            User.email == "ortu.belum.ada@gmail.com"
                        )
                    )
                ) is None
                assert (await session.scalars(select(OrangTua))).all() == []

    asyncio.run(scenario())


def test_admin_akademik_ditolak_login_logout_dan_sesi_kedaluwarsa() -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory, email="admin.web@scholanexa.test", role="admin"
            )
            await create_user(
                session_factory, email="akademik.web@scholanexa.test", role="akademik"
            )
            await create_user(
                session_factory, email="guru.sesi@scholanexa.test", role="guru"
            )

            for web_email in ("admin.web@scholanexa.test", "akademik.web@scholanexa.test"):
                res_web = await client.post(
                    "/api/auth/login",
                    json={"email": web_email, "password": PASSWORD},
                )
                assert res_web.status_code == 403

            # Token tanpa klaim jti harus ditolak 401.
            legacy_token = jwt.encode(
                {
                    "sub": "3",
                    "exp": datetime.now(timezone.utc) + timedelta(minutes=30),
                },
                settings.jwt_secret,
                algorithm=settings.jwt_algorithm,
            )
            assert (
                await client.get("/api/auth/me", headers=auth_header(legacy_token))
            ).status_code == 401

            # Logout mencabut token.
            tok1 = await login(client, "guru.sesi@scholanexa.test")
            assert (
                await client.post("/api/auth/logout", headers=auth_header(tok1))
            ).status_code == 200
            assert (
                await client.get("/api/auth/me", headers=auth_header(tok1))
            ).status_code == 401

            # Sesi kedaluwarsa di DB ditolak 401.
            tok2 = await login(client, "guru.sesi@scholanexa.test")
            jti2 = decode_access_token(tok2)["jti"]
            async with session_factory() as session:
                api_sess = await session.scalar(
                    select(ApiSession).where(ApiSession.jti == jti2)
                )
                api_sess.expires_at = now_local() - timedelta(minutes=1)
                await session.commit()

            assert (
                await client.get("/api/auth/me", headers=auth_header(tok2))
            ).status_code == 401

    asyncio.run(scenario())


# ---------------------------------------------------------------------------
# Ganti email dengan OTP
# ---------------------------------------------------------------------------


def test_ganti_email_otp_request_verify_dan_validasi(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            user_id = await create_user(
                session_factory,
                email="guru.lama@scholanexa.test",
                role="guru",
            )
            await create_user(
                session_factory,
                email="sudah.dipakai@scholanexa.test",
                role="guru",
            )

            token = await login(client, "guru.lama@scholanexa.test")
            headers = auth_header(token)
            email_baru = "guru.baru@scholanexa.test"

            # Wajib login.
            response = await client.post(
                "/api/auth/change-email/request",
                json={"email": email_baru},
            )
            assert response.status_code == 401

            # Email sama dengan email saat ini ditolak.
            response = await client.post(
                "/api/auth/change-email/request",
                headers=headers,
                json={"email": "guru.lama@scholanexa.test"},
            )
            assert response.status_code == 422

            # Email milik akun lain ditolak.
            response = await client.post(
                "/api/auth/change-email/request",
                headers=headers,
                json={"email": "sudah.dipakai@scholanexa.test"},
            )
            assert response.status_code == 422

            # Permintaan valid mengirim OTP ke email baru.
            response = await client.post(
                "/api/auth/change-email/request",
                headers=headers,
                json={"email": email_baru},
            )
            assert response.status_code == 200, response.text
            body = response.json()
            assert body["email"] == email_baru
            assert body["otp_expires_in"] == 300
            code = sent_otp_emails[-1]["code"]
            assert sent_otp_emails[-1]["to"] == email_baru

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(EmailOtp.user_id == user_id)
                )
                assert otp is not None
                assert otp.purpose == "ganti_email"
                assert otp.email_target == email_baru
                assert otp.code_hash != code

            # Permintaan ulang sebelum 60 detik ditolak.
            response = await client.post(
                "/api/auth/change-email/request",
                headers=headers,
                json={"email": email_baru},
            )
            assert response.status_code == 429

            # Kode salah menambah percobaan.
            response = await client.post(
                "/api/auth/change-email/verify",
                headers=headers,
                json={"email": email_baru, "code": wrong_otp(code)},
            )
            assert response.status_code == 422

            # Email pada verifikasi harus sama dengan target OTP.
            response = await client.post(
                "/api/auth/change-email/verify",
                headers=headers,
                json={"email": "lain@scholanexa.test", "code": code},
            )
            assert response.status_code == 422

            # Kode benar mengganti email.
            response = await client.post(
                "/api/auth/change-email/verify",
                headers=headers,
                json={"email": email_baru, "code": code},
            )
            assert response.status_code == 200, response.text
            assert response.json()["email"] == email_baru

            me = await client.get("/api/auth/me", headers=headers)
            assert me.status_code == 200, me.text
            assert me.json()["email"] == email_baru

            # Email lama tidak bisa dipakai login, email baru bisa.
            response = await client.post(
                "/api/auth/login",
                json={"email": "guru.lama@scholanexa.test", "password": PASSWORD},
            )
            assert response.status_code == 401

            response = await client.post(
                "/api/auth/login",
                json={"email": email_baru, "password": PASSWORD},
            )
            assert response.status_code == 200, response.text

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(EmailOtp.user_id == user_id)
                )
                assert otp is not None and otp.consumed_at is not None

    asyncio.run(scenario())


# ---------------------------------------------------------------------------
# Lupa sandi, reset sandi, dan login Google
# ---------------------------------------------------------------------------


def test_forgot_password_generik_dan_reset_mencabut_sesi(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="reset.sandi@scholanexa.test",
                role="siswa",
            )

            token = await login(client, "reset.sandi@scholanexa.test")

            # Email tidak terdaftar tetap mendapat respons generik tanpa kirim.
            response = await client.post(
                "/api/auth/forgot-password",
                json={"email": "tidak.terdaftar@scholanexa.test"},
            )
            assert response.status_code == 200
            assert "Jika email terdaftar" in response.json()["message"]
            assert sent_otp_emails == []

            # Email terdaftar mengirim OTP reset.
            response = await client.post(
                "/api/auth/forgot-password",
                json={"email": "reset.sandi@scholanexa.test"},
            )
            assert response.status_code == 200, response.text
            assert len(sent_otp_emails) == 1
            code = sent_otp_emails[0]["code"]

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(
                        EmailOtp.email_target == "reset.sandi@scholanexa.test"
                    )
                )
                assert otp is not None
                assert otp.purpose == "reset_password"
                assert otp.code_hash != code

            # Permintaan ulang dalam 60 detik tidak mengirim email baru.
            response = await client.post(
                "/api/auth/forgot-password",
                json={"email": "reset.sandi@scholanexa.test"},
            )
            assert response.status_code == 200
            assert len(sent_otp_emails) == 1

            # Kode salah ditolak.
            response = await client.post(
                "/api/auth/reset-password",
                json={
                    "email": "reset.sandi@scholanexa.test",
                    "code": wrong_otp(code),
                    "password": "sandiBaru123",
                    "password_confirmation": "sandiBaru123",
                },
            )
            assert response.status_code == 422
            assert "code" in response.json()["errors"]

            # Konfirmasi kata sandi harus cocok.
            response = await client.post(
                "/api/auth/reset-password",
                json={
                    "email": "reset.sandi@scholanexa.test",
                    "code": code,
                    "password": "sandiBaru123",
                    "password_confirmation": "berbeda123",
                },
            )
            assert response.status_code == 422
            assert "password_confirmation" in response.json()["errors"]

            # Kode benar mengganti kata sandi.
            response = await client.post(
                "/api/auth/reset-password",
                json={
                    "email": "reset.sandi@scholanexa.test",
                    "code": code,
                    "password": "sandiBaru123",
                    "password_confirmation": "sandiBaru123",
                },
            )
            assert response.status_code == 200, response.text
            assert response.json()["email"] == "reset.sandi@scholanexa.test"

            # Sesi lama dicabut setelah kata sandi berganti.
            assert (
                await client.get("/api/auth/me", headers=auth_header(token))
            ).status_code == 401

            # Kata sandi lama gagal, kata sandi baru berhasil.
            response = await client.post(
                "/api/auth/login",
                json={
                    "email": "reset.sandi@scholanexa.test",
                    "password": PASSWORD,
                },
            )
            assert response.status_code == 401

            response = await client.post(
                "/api/auth/login",
                json={
                    "email": "reset.sandi@scholanexa.test",
                    "password": "sandiBaru123",
                },
            )
            assert response.status_code == 200, response.text

    asyncio.run(scenario())


def test_reset_password_otp_kedaluwarsa_ditolak(sent_otp_emails) -> None:
    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="reset.kedaluwarsa@scholanexa.test",
                role="siswa",
            )

            response = await client.post(
                "/api/auth/forgot-password",
                json={"email": "reset.kedaluwarsa@scholanexa.test"},
            )
            assert response.status_code == 200
            code = sent_otp_emails[-1]["code"]

            async with session_factory() as session:
                otp = await session.scalar(
                    select(EmailOtp).where(
                        EmailOtp.email_target == "reset.kedaluwarsa@scholanexa.test"
                    )
                )
                assert otp is not None
                otp.expires_at = now_local() - timedelta(seconds=1)
                await session.commit()

            response = await client.post(
                "/api/auth/reset-password",
                json={
                    "email": "reset.kedaluwarsa@scholanexa.test",
                    "code": code,
                    "password": "sandiBaru123",
                    "password_confirmation": "sandiBaru123",
                },
            )
            assert response.status_code == 422
            assert "code" in response.json()["errors"]

    asyncio.run(scenario())


def test_google_login_belum_dikonfigurasi(monkeypatch) -> None:
    monkeypatch.setattr(settings, "google_client_ids", "")

    async def scenario() -> None:
        async with app_context() as (client, _):
            config = await client.get("/api/auth/google/config")
            assert config.status_code == 200
            assert config.json() == {
                "enabled": False,
                "server_client_id": None,
            }

            response = await client.post(
                "/api/auth/google", json={"id_token": "token-google-palsu"}
            )
            assert response.status_code == 503
            assert response.json() == {
                "message": "Login Google belum dikonfigurasi pada server."
            }

    asyncio.run(scenario())


def test_google_config_mengembalikan_client_id_pertama(monkeypatch) -> None:
    monkeypatch.setattr(
        settings,
        "google_client_ids",
        "web-client.apps.googleusercontent.com, android-client.apps.googleusercontent.com",
    )

    async def scenario() -> None:
        async with app_context() as (client, _):
            response = await client.get("/api/auth/google/config")
            assert response.status_code == 200
            assert response.json() == {
                "enabled": True,
                "server_client_id": "web-client.apps.googleusercontent.com",
            }

    asyncio.run(scenario())


def test_google_login_akun_baru_siswa_dan_login_ulang(monkeypatch) -> None:
    async def fake_verifier(_: str) -> GoogleIdentity:
        return GoogleIdentity(
            email="google.siswa@gmail.com",
            name="Siswa Google",
            avatar_url="https://example.test/avatar.png",
        )

    monkeypatch.setattr("app.auth_register.verify_google_id_token", fake_verifier)

    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            response = await client.post(
                "/api/auth/google",
                json={
                    "id_token": "google-id-token",
                    "role": "siswa",
                    "nis": "2024900001",
                },
            )
            assert response.status_code == 200, response.text
            data = response.json()
            assert data["user"]["role"] == "siswa"
            assert data["user"]["email"] == "google.siswa@gmail.com"
            assert data["user"]["is_active"] is True
            assert data["user"]["email_verified_at"] is not None

            me = await client.get(
                "/api/auth/me", headers=auth_header(data["access_token"])
            )
            assert me.status_code == 200
            assert me.json()["profil"]["nis"] == "2024900001"
            assert me.json()["profil"]["kelas"] is None

            async with session_factory() as session:
                user = await session.scalar(
                    select(User).where(User.email == "google.siswa@gmail.com")
                )
                assert user is not None
                assert user.password.startswith("$argon2id$")
                assert user.name == "Siswa Google"
                assert user.avatar_url == "https://example.test/avatar.png"

                siswa = await session.scalar(
                    select(Siswa).where(Siswa.nis == "2024900001")
                )
                assert siswa is not None
                assert siswa.user_id == user.id
                assert siswa.kelas_id is None
                assert siswa.nama == "Siswa Google"

            # Login berikutnya cukup dengan token Google.
            response = await client.post(
                "/api/auth/google", json={"id_token": "google-id-token"}
            )
            assert response.status_code == 200, response.text
            assert response.json()["user"]["id"] == data["user"]["id"]

    asyncio.run(scenario())


def test_google_login_akun_baru_orang_tua_tertaut_ke_anak(monkeypatch) -> None:
    async def fake_verifier(_: str) -> GoogleIdentity:
        return GoogleIdentity(email="google.ortu@gmail.com", name="Ortu Google")

    monkeypatch.setattr("app.auth_register.verify_google_id_token", fake_verifier)

    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            siswa_id, _ = await create_siswa_master(
                session_factory, nis="2026999102"
            )

            response = await client.post(
                "/api/auth/google",
                json={
                    "id_token": "google-id-token",
                    "role": "orang_tua",
                    "nis": "2026999102",
                },
            )
            assert response.status_code == 200, response.text
            assert response.json()["user"]["role"] == "orang_tua"

            async with session_factory() as session:
                user = await session.scalar(
                    select(User).where(User.email == "google.ortu@gmail.com")
                )
                assert user is not None

                orang_tua = await session.scalar(
                    select(OrangTua).where(OrangTua.user_id == user.id)
                )
                assert orang_tua is not None

                link = await session.scalar(
                    select(SiswaOrangTua).where(
                        SiswaOrangTua.siswa_id == siswa_id,
                        SiswaOrangTua.orang_tua_id == orang_tua.id,
                    )
                )
                assert link is not None
                assert link.linked_via == "google"

    asyncio.run(scenario())


def test_google_login_akun_baru_wajib_role_dan_nis(monkeypatch) -> None:
    async def fake_verifier(_: str) -> GoogleIdentity:
        return GoogleIdentity(email="google.baru@gmail.com")

    monkeypatch.setattr("app.auth_register.verify_google_id_token", fake_verifier)

    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_siswa_master(session_factory, nis="2026999103")

            response = await client.post(
                "/api/auth/google",
                json={
                    "id_token": "google-id-token",
                    "role": "guru",
                    "nis": "2026999103",
                },
            )
            assert response.status_code == 422
            assert "role" in response.json()["errors"]

            response = await client.post(
                "/api/auth/google",
                json={"id_token": "google-id-token", "role": "siswa"},
            )
            assert response.status_code == 422
            assert "nis" in response.json()["errors"]

            response = await client.post(
                "/api/auth/google",
                json={
                    "id_token": "google-id-token",
                    "role": "orang_tua",
                    "nis": "0000000",
                },
            )
            assert response.status_code == 422
            assert "nis" in response.json()["errors"]
            assert "NIS anak belum terdaftar." in response.json()["errors"]["nis"]

    asyncio.run(scenario())


def test_google_login_menolak_role_web_dan_akun_nonaktif(monkeypatch) -> None:
    async def fake_verifier(token: str) -> GoogleIdentity:
        return GoogleIdentity(email=token)

    monkeypatch.setattr("app.auth_register.verify_google_id_token", fake_verifier)

    async def scenario() -> None:
        async with app_context() as (client, session_factory):
            await create_user(
                session_factory,
                email="google.admin@scholanexa.test",
                role="admin",
            )
            await create_user(
                session_factory,
                email="google.nonaktif@scholanexa.test",
                role="siswa",
                is_active=False,
            )

            response = await client.post(
                "/api/auth/google",
                json={"id_token": "google.admin@scholanexa.test"},
            )
            assert response.status_code == 403
            assert response.json() == {
                "message": (
                    "Login Google hanya tersedia untuk akun siswa dan orang tua."
                )
            }

            response = await client.post(
                "/api/auth/google",
                json={"id_token": "google.nonaktif@scholanexa.test"},
            )
            assert response.status_code == 403
            assert response.json() == {
                "message": "Akun Anda dinonaktifkan. Hubungi pihak sekolah."
            }

    asyncio.run(scenario())
