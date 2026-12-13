"""Test unduh lampiran materi/tugas/jawaban beserta matriks otorisasi role."""

import asyncio
from datetime import timedelta

from app.config import settings
from app.models import Materi, PengumpulanTugas, Tugas
from app.utils import now_local
from tests.test_graphql import create_user, issue_session_token
from tests.test_graphql_queries import build_scenario, gql_ctx


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _write_upload(tmp_path, kategori: str, stored_name: str, content: bytes) -> str:
    folder = tmp_path / kategori
    folder.mkdir(parents=True, exist_ok=True)
    (folder / stored_name).write_bytes(content)
    return f"/api/uploads/{kategori}/{stored_name}"


async def _add_materi(
    session_factory,
    *,
    guru_id: int,
    mata_pelajaran_id: int,
    kelas_id: int,
    file_path: str,
    file_name: str,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Materi(
            guru_id=guru_id,
            mata_pelajaran_id=mata_pelajaran_id,
            kelas_id=kelas_id,
            judul="Materi Unduh",
            deskripsi="Materi contoh",
            file_path=file_path,
            file_name=file_name,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def _add_tugas(
    session_factory,
    *,
    guru_id: int,
    mata_pelajaran_id: int,
    kelas_id: int,
    file_path: str,
    file_name: str,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Tugas(
            guru_id=guru_id,
            mata_pelajaran_id=mata_pelajaran_id,
            kelas_id=kelas_id,
            judul="Tugas Unduh",
            deskripsi="Tugas contoh",
            file_path=file_path,
            file_name=file_name,
            deadline=now + timedelta(days=1),
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def _add_pengumpulan(
    session_factory,
    *,
    tugas_id: int,
    siswa_id: int,
    file_jawaban: str,
    file_name: str,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = PengumpulanTugas(
            tugas_id=tugas_id,
            siswa_id=siswa_id,
            file_jawaban=file_jawaban,
            file_name=file_name,
            waktu_kumpul=now,
            status="dikumpulkan",
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


def test_unduh_lampiran_matriks_otorisasi(monkeypatch, tmp_path) -> None:
    async def scenario() -> None:
        monkeypatch.setattr(settings, "upload_dir", str(tmp_path))

        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)

            materi_path = _write_upload(
                tmp_path, "materi", "materi-a.pdf", b"%PDF materi kelas A"
            )
            tugas_path = _write_upload(
                tmp_path, "tugas", "tugas-a.pdf", b"%PDF tugas kelas A"
            )
            jawaban_path = _write_upload(
                tmp_path, "jawaban", "jawaban-a.pdf", b"%PDF jawaban siswa A"
            )

            await _add_materi(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                file_path=materi_path,
                file_name="materi-a.pdf",
            )
            tugas_id = await _add_tugas(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                file_path=tugas_path,
                file_name="tugas-a.pdf",
            )
            await _add_pengumpulan(
                session_factory,
                tugas_id=tugas_id,
                siswa_id=data.siswa_a,
                file_jawaban=jawaban_path,
                file_name="jawaban-a.pdf",
            )

            admin_id = await create_user(
                session_factory, name="Admin", email="admin.upload@test", role="admin"
            )

            tokens = {
                "guru_a": await issue_session_token(session_factory, data.guru_a_user),
                "guru_b": await issue_session_token(session_factory, data.guru_b_user),
                "siswa_a": await issue_session_token(session_factory, data.siswa_a_user),
                "siswa_b": await issue_session_token(session_factory, data.siswa_b_user),
                "ortu_a": await issue_session_token(session_factory, data.ortu_a_user),
                "ortu_b": await issue_session_token(session_factory, data.ortu_b_user),
                "admin": await issue_session_token(session_factory, admin_id),
            }

            async def get(path: str, token: str | None):
                headers = _auth(token) if token else {}
                return await client.get(path, headers=headers)

            # Tanpa token -> 401.
            assert (await get(materi_path, None)).status_code == 401

            # Guru pemilik dan admin/akademik boleh mengunduh.
            for role in ("guru_a", "admin"):
                res = await get(materi_path, tokens[role])
                assert res.status_code == 200, (role, res.text)
                assert res.content == b"%PDF materi kelas A"
                assert "materi-a.pdf" in res.headers["content-disposition"]

            res = await get(tugas_path, tokens["guru_a"])
            assert res.status_code == 200
            assert res.content == b"%PDF tugas kelas A"

            # Guru lain tidak boleh.
            assert (await get(materi_path, tokens["guru_b"])).status_code == 403
            assert (await get(tugas_path, tokens["guru_b"])).status_code == 403
            assert (await get(jawaban_path, tokens["guru_b"])).status_code == 403

            # Siswa sekelas boleh materi & tugas; siswa lain tidak.
            assert (await get(materi_path, tokens["siswa_a"])).status_code == 200
            assert (await get(tugas_path, tokens["siswa_a"])).status_code == 200
            assert (await get(materi_path, tokens["siswa_b"])).status_code == 403
            assert (await get(tugas_path, tokens["siswa_b"])).status_code == 403

            # Jawaban hanya milik siswa sendiri.
            res = await get(jawaban_path, tokens["siswa_a"])
            assert res.status_code == 200
            assert res.content == b"%PDF jawaban siswa A"
            assert (await get(jawaban_path, tokens["siswa_b"])).status_code == 403

            # Guru pemilik tugas boleh mengunduh jawaban siswanya.
            assert (await get(jawaban_path, tokens["guru_a"])).status_code == 200

            # Orang tua hanya jawaban anak tertaut.
            assert (await get(jawaban_path, tokens["ortu_a"])).status_code == 200
            assert (await get(jawaban_path, tokens["ortu_b"])).status_code == 403

            # Orang tua boleh melihat materi/tugas kelas anaknya.
            assert (await get(materi_path, tokens["ortu_a"])).status_code == 200
            assert (await get(materi_path, tokens["ortu_b"])).status_code == 403

            # Berkas tidak terdaftar / path traversal / kategori salah -> 404.
            assert (
                await get("/api/uploads/materi/tidak-ada.pdf", tokens["admin"])
            ).status_code == 404
            assert (
                await get(
                    "/api/uploads/materi/..%2F..%2Fetc%2Fpasswd", tokens["admin"]
                )
            ).status_code == 404
            assert (
                await get("/api/uploads/rahasia/x.pdf", tokens["admin"])
            ).status_code == 404

    asyncio.run(scenario())


def test_cors_flutter_web() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, _, _):
            res = await client.options(
                "/api/materi",
                headers={
                    "Origin": "http://localhost:5000",
                    "Access-Control-Request-Method": "GET",
                    "Access-Control-Request-Headers": "authorization",
                },
            )
            assert res.status_code == 200
            assert res.headers["access-control-allow-origin"] in (
                "*",
                "http://localhost:5000",
            )
            assert "authorization" in res.headers["access-control-allow-headers"].lower()

    asyncio.run(scenario())
