"""Test otorisasi REST mobile (siswa/orang tua) dan unggah berkas fisik."""

import asyncio
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal

from sqlalchemy import select

from app.config import settings
from app.midtrans import signature_key
from app.models import (
    Absensi,
    Jadwal,
    Materi,
    NilaiSemester,
    PengumpulanTugas,
    Siswa,
    Tagihan,
    TransaksiPembayaran,
    Tugas,
)
from app.utils import now_local
from tests.test_graphql import create_user, issue_session_token
from tests.test_graphql_queries import add_kelas, build_scenario, gql_ctx


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _data(body: dict) -> list[dict]:
    return body["data"]


async def _add_materi(
    session_factory, *, guru_id: int, mata_pelajaran_id: int, kelas_id: int, judul: str
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Materi(
            guru_id=guru_id,
            mata_pelajaran_id=mata_pelajaran_id,
            kelas_id=kelas_id,
            judul=judul,
            deskripsi="Materi contoh",
            file_path=None,
            file_name=None,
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
    judul: str,
    deadline,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Tugas(
            guru_id=guru_id,
            mata_pelajaran_id=mata_pelajaran_id,
            kelas_id=kelas_id,
            judul=judul,
            deskripsi="Tugas contoh",
            file_path=None,
            file_name=None,
            deadline=deadline,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def _add_nilai(
    session_factory,
    *,
    siswa_id: int,
    mata_pelajaran_id: int,
    guru_id: int,
    kelas_id: int,
    tahun_ajaran_id: int,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = NilaiSemester(
            siswa_id=siswa_id,
            mata_pelajaran_id=mata_pelajaran_id,
            guru_id=guru_id,
            kelas_id=kelas_id,
            tahun_ajaran_id=tahun_ajaran_id,
            semester="ganjil",
            nilai=Decimal("80.00"),
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def _add_absensi(
    session_factory,
    *,
    jadwal_id: int,
    siswa_id: int,
    guru_id: int,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Absensi(
            jadwal_id=jadwal_id,
            siswa_id=siswa_id,
            guru_id=guru_id,
            tanggal=date(2026, 12, 1),
            status_kehadiran="hadir",
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def _add_tagihan(
    session_factory, *, siswa_id: int, jenis: str = "spp", nominal: int = 250000
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Tagihan(
            siswa_id=siswa_id,
            jenis=jenis,
            periode="2026-12",
            nominal=nominal,
            jatuh_tempo=(now + timedelta(days=10)).date(),
            status="belum",
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


def test_siswa_hanya_melihat_data_kelas_dan_dirinya() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            materi_a = await _add_materi(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Materi A",
            )
            materi_b = await _add_materi(
                session_factory,
                guru_id=data.guru_b,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_b,
                judul="Materi B",
            )
            tugas_a = await _add_tugas(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Tugas A",
                deadline=now_local() + timedelta(days=1),
            )
            tugas_b = await _add_tugas(
                session_factory,
                guru_id=data.guru_b,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_b,
                judul="Tugas B",
                deadline=now_local() + timedelta(days=1),
            )
            nilai_a = await _add_nilai(
                session_factory,
                siswa_id=data.siswa_a,
                mata_pelajaran_id=data.mapel_1,
                guru_id=data.guru_a,
                kelas_id=data.kelas_a,
                tahun_ajaran_id=data.ta,
            )
            nilai_b = await _add_nilai(
                session_factory,
                siswa_id=data.siswa_b,
                mata_pelajaran_id=data.mapel_1,
                guru_id=data.guru_b,
                kelas_id=data.kelas_b,
                tahun_ajaran_id=data.ta,
            )

            async with session_factory() as session:
                jadwal_a = await session.scalar(
                    select(Jadwal.id)
                    .where(Jadwal.kelas_id == data.kelas_a)
                    .limit(1)
                )

            absensi_a = await _add_absensi(
                session_factory,
                jadwal_id=jadwal_a,
                siswa_id=data.siswa_a,
                guru_id=data.guru_a,
            )
            absensi_b = await _add_absensi(
                session_factory,
                jadwal_id=jadwal_a,
                siswa_id=data.siswa_b,
                guru_id=data.guru_a,
            )

            token = await issue_session_token(session_factory, data.siswa_a_user)
            headers = _auth(token)

            res_materi = await client.get("/api/materi", headers=headers)
            assert res_materi.status_code == 200, res_materi.text
            assert [row["id"] for row in _data(res_materi.json())] == [materi_a]

            res_materi_lain = await client.get(
                f"/api/materi/{materi_b}", headers=headers
            )
            assert res_materi_lain.status_code == 403

            res_tugas = await client.get("/api/tugas", headers=headers)
            assert res_tugas.status_code == 200, res_tugas.text
            assert [row["id"] for row in _data(res_tugas.json())] == [tugas_a]

            res_tugas_lain = await client.get(
                f"/api/tugas/{tugas_b}", headers=headers
            )
            assert res_tugas_lain.status_code == 403

            res_nilai = await client.get("/api/nilai-semester", headers=headers)
            assert res_nilai.status_code == 200, res_nilai.text
            assert [row["id"] for row in _data(res_nilai.json())] == [nilai_a]

            res_nilai_lain = await client.get(
                f"/api/nilai-semester/{nilai_b}", headers=headers
            )
            assert res_nilai_lain.status_code == 403

            res_absensi = await client.get("/api/absensi", headers=headers)
            assert res_absensi.status_code == 200, res_absensi.text
            assert [row["id"] for row in _data(res_absensi.json())] == [absensi_a]

            res_absensi_lain = await client.get(
                f"/api/absensi/{absensi_b}", headers=headers
            )
            assert res_absensi_lain.status_code == 403

            res_bank = await client.get("/api/bank-soal", headers=headers)
            assert res_bank.status_code == 403

            res_tagihan = await client.get("/api/tagihan", headers=headers)
            assert res_tagihan.status_code == 200, res_tagihan.text
            assert _data(res_tagihan.json()) == []

            res_tugas_baru = await client.post(
                "/api/tugas",
                headers=headers,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "kelas_id": data.kelas_a,
                    "judul": "Tidak boleh",
                    "deadline": (now_local() + timedelta(days=1)).isoformat(),
                },
            )
            assert res_tugas_baru.status_code == 403

    asyncio.run(scenario())


def test_orang_tua_hanya_melihat_absensi_anak_tertaut() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)

            async with session_factory() as session:
                jadwal_a = await session.scalar(
                    select(Jadwal.id)
                    .where(Jadwal.kelas_id == data.kelas_a)
                    .limit(1)
                )

            absensi_a = await _add_absensi(
                session_factory,
                jadwal_id=jadwal_a,
                siswa_id=data.siswa_a,
                guru_id=data.guru_a,
            )
            absensi_b = await _add_absensi(
                session_factory,
                jadwal_id=jadwal_a,
                siswa_id=data.siswa_b,
                guru_id=data.guru_a,
            )

            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.get("/api/absensi", headers=headers)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [absensi_a]

            res_anak = await client.get(
                f"/api/absensi?siswa_id={data.siswa_a}", headers=headers
            )
            assert res_anak.status_code == 200, res_anak.text
            assert [row["id"] for row in _data(res_anak.json())] == [absensi_a]

            res_bukan_anak = await client.get(
                f"/api/absensi?siswa_id={data.siswa_b}", headers=headers
            )
            assert res_bukan_anak.status_code == 403

            token_b = await issue_session_token(
                session_factory, data.ortu_b_user
            )
            res_b = await client.get("/api/absensi", headers=_auth(token_b))
            assert res_b.status_code == 200, res_b.text
            assert [row["id"] for row in _data(res_b.json())] == [absensi_b]

    asyncio.run(scenario())


def test_siswa_mengumpulkan_tugas_miliknya_dan_tidak_bisa_menilai() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tugas_a = await _add_tugas(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Tugas A",
                deadline=now_local() + timedelta(days=1),
            )
            tugas_b = await _add_tugas(
                session_factory,
                guru_id=data.guru_b,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_b,
                judul="Tugas B",
                deadline=now_local() + timedelta(days=1),
            )
            token = await issue_session_token(session_factory, data.siswa_a_user)
            headers = _auth(token)
            now_iso = now_local().isoformat()

            payload = {
                "tugas_id": tugas_a,
                "siswa_id": data.siswa_a,
                "file_jawaban": "/uploads/jawaban/a.pdf",
                "file_name": "a.pdf",
                "waktu_kumpul": now_iso,
                "status": "dinilai",
                "nilai": 100,
                "catatan_guru": "Curang",
                "dinilai_oleh": data.guru_a_user,
                "dinilai_at": now_iso,
            }
            res = await client.post(
                "/api/pengumpulan-tugas", headers=headers, json=payload
            )
            assert res.status_code == 200, res.text

            async with session_factory() as session:
                row = await session.scalar(
                    select(PengumpulanTugas).where(
                        PengumpulanTugas.tugas_id == tugas_a,
                        PengumpulanTugas.siswa_id == data.siswa_a,
                    )
                )
                assert row is not None
                assert row.status == "dikumpulkan"
                assert row.nilai is None
                assert row.dinilai_oleh is None
                assert row.dinilai_at is None
                assert row.waktu_kumpul is not None

            res_spoof = await client.post(
                "/api/pengumpulan-tugas",
                headers=headers,
                json={**payload, "siswa_id": data.siswa_b},
            )
            assert res_spoof.status_code == 403

            res_lain = await client.post(
                "/api/pengumpulan-tugas",
                headers=headers,
                json={**payload, "tugas_id": tugas_b},
            )
            assert res_lain.status_code == 403

    asyncio.run(scenario())


def test_orang_tua_hanya_tagihan_anak_tertaut_dan_pembayaran_pending() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a, nominal=250000
            )
            tagihan_b = await _add_tagihan(
                session_factory, siswa_id=data.siswa_b, nominal=300000
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.get("/api/tagihan", headers=headers)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [tagihan_a]

            res_show = await client.get(f"/api/tagihan/{tagihan_a}", headers=headers)
            assert res_show.status_code == 200, res_show.text

            res_lain = await client.get(
                f"/api/tagihan/{tagihan_b}", headers=headers
            )
            assert res_lain.status_code == 403

            res_filter = await client.get(
                f"/api/tagihan?siswa_id={data.siswa_b}", headers=headers
            )
            assert res_filter.status_code == 403

            res_bayar = await client.post(
                "/api/pembayaran",
                headers=headers,
                json={
                    "tagihan_id": tagihan_a,
                    "orang_tua_id": data.ortu_b,
                    "order_id": "INV-TEST-1",
                    "gross_amount": 1,
                    "transaction_status": "settlement",
                    "paid_at": now_local().isoformat(),
                },
            )
            assert res_bayar.status_code == 201, res_bayar.text
            transaksi = res_bayar.json()
            assert transaksi["orang_tua_id"] == data.ortu_a
            assert transaksi["gross_amount"] == 250000
            assert transaksi["transaction_status"] == "pending"
            assert transaksi["paid_at"] is None

            async with session_factory() as session:
                tagihan = await session.get(Tagihan, tagihan_a)
                assert tagihan is not None
                assert tagihan.status == "belum"
                assert tagihan.paid_at is None

            res_bayar_lain = await client.post(
                "/api/pembayaran",
                headers=headers,
                json={
                    "tagihan_id": tagihan_b,
                    "orang_tua_id": data.ortu_a,
                    "order_id": "INV-TEST-2",
                },
            )
            assert res_bayar_lain.status_code == 403

    asyncio.run(scenario())


def test_siswa_hanya_melihat_tagihannya_sendiri() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a
            )
            tagihan_b = await _add_tagihan(
                session_factory, siswa_id=data.siswa_b
            )
            token = await issue_session_token(session_factory, data.siswa_a_user)
            headers = _auth(token)

            res = await client.get("/api/tagihan", headers=headers)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [tagihan_a]

            res_show = await client.get(
                f"/api/tagihan/{tagihan_a}", headers=headers
            )
            assert res_show.status_code == 200, res_show.text

            res_lain = await client.get(
                f"/api/tagihan/{tagihan_b}", headers=headers
            )
            assert res_lain.status_code == 403

            res_filter = await client.get(
                f"/api/tagihan?siswa_id={data.siswa_b}", headers=headers
            )
            assert res_filter.status_code == 403

    asyncio.run(scenario())


def test_upload_materi_tugas_dan_jawaban(monkeypatch, tmp_path) -> None:
    async def scenario() -> None:
        monkeypatch.setattr(settings, "upload_dir", str(tmp_path))

        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            materi_id = await _add_materi(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Materi Upload",
            )
            tugas_id = await _add_tugas(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Tugas Upload",
                deadline=now_local() + timedelta(days=1),
            )
            token_guru = await issue_session_token(
                session_factory, data.guru_a_user
            )
            headers_guru = _auth(token_guru)

            res_materi = await client.post(
                f"/api/materi/{materi_id}/upload",
                headers=headers_guru,
                files={"file": ("materi.pdf", b"%PDF-1.4 materi", "application/pdf")},
            )
            assert res_materi.status_code == 200, res_materi.text
            body_materi = res_materi.json()
            assert body_materi["file_name"] == "materi.pdf"
            assert body_materi["file_path"].startswith("/api/uploads/materi/")
            assert (tmp_path / "materi").is_dir()

            res_tugas = await client.post(
                f"/api/tugas/{tugas_id}/upload",
                headers=headers_guru,
                files={"file": ("tugas.docx", b"isi tugas", "application/octet-stream")},
            )
            assert res_tugas.status_code == 200, res_tugas.text
            assert res_tugas.json()["file_name"] == "tugas.docx"
            assert res_tugas.json()["file_path"].startswith("/api/uploads/tugas/")

            # Siswa mengumpulkan lalu mengunggah jawaban fisik.
            token_siswa = await issue_session_token(
                session_factory, data.siswa_a_user
            )
            headers_siswa = _auth(token_siswa)
            res_kumpul = await client.post(
                "/api/pengumpulan-tugas",
                headers=headers_siswa,
                json={
                    "tugas_id": tugas_id,
                    "siswa_id": data.siswa_a,
                    "file_jawaban": "/uploads/jawaban/sementara.pdf",
                    "waktu_kumpul": now_local().isoformat(),
                    "status": "dikumpulkan",
                },
            )
            assert res_kumpul.status_code == 200, res_kumpul.text

            async with session_factory() as session:
                pengumpulan_id = await session.scalar(
                    select(PengumpulanTugas.id).where(
                        PengumpulanTugas.tugas_id == tugas_id,
                        PengumpulanTugas.siswa_id == data.siswa_a,
                    )
                )

            res_jawaban = await client.post(
                f"/api/pengumpulan-tugas/{pengumpulan_id}/upload",
                headers=headers_siswa,
                files={"file": ("jawaban.pdf", b"%PDF jawaban", "application/pdf")},
            )
            assert res_jawaban.status_code == 200, res_jawaban.text
            assert res_jawaban.json()["file_name"] == "jawaban.pdf"
            assert res_jawaban.json()["file_jawaban"].startswith(
                "/api/uploads/jawaban/"
            )

            # Ekstensi berbahaya ditolak.
            res_ext = await client.post(
                f"/api/materi/{materi_id}/upload",
                headers=headers_guru,
                files={"file": ("virus.exe", b"x", "application/octet-stream")},
            )
            assert res_ext.status_code == 422, res_ext.text
            assert "file" in res_ext.json()["errors"]

            # Ukuran melebihi batas ditolak (batas dikecilkan untuk tes).
            monkeypatch.setattr("app.uploads.MAX_UPLOAD_BYTES", 5)
            res_besar = await client.post(
                f"/api/materi/{materi_id}/upload",
                headers=headers_guru,
                files={"file": ("besar.pdf", b"123456", "application/pdf")},
            )
            assert res_besar.status_code == 422, res_besar.text

    asyncio.run(scenario())


def test_orang_tua_melihat_nilai_anak_tertaut() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            nilai_a = await _add_nilai(
                session_factory,
                siswa_id=data.siswa_a,
                mata_pelajaran_id=data.mapel_1,
                guru_id=data.guru_a,
                kelas_id=data.kelas_a,
                tahun_ajaran_id=data.ta,
            )
            nilai_b = await _add_nilai(
                session_factory,
                siswa_id=data.siswa_b,
                mata_pelajaran_id=data.mapel_1,
                guru_id=data.guru_b,
                kelas_id=data.kelas_b,
                tahun_ajaran_id=data.ta,
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.get("/api/nilai-semester", headers=headers)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [nilai_a]

            res_show = await client.get(
                f"/api/nilai-semester/{nilai_a}", headers=headers
            )
            assert res_show.status_code == 200, res_show.text

            res_lain = await client.get(
                f"/api/nilai-semester/{nilai_b}", headers=headers
            )
            assert res_lain.status_code == 403

            res_filter = await client.get(
                f"/api/nilai-semester?siswa_id={data.siswa_b}", headers=headers
            )
            assert res_filter.status_code == 403

    asyncio.run(scenario())


def test_alur_pembelajaran_inti_end_to_end() -> None:
    """Guru membuat materi/tugas, siswa mengumpulkan, guru menilai, siswa melihat."""

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            headers_guru = _auth(
                await issue_session_token(session_factory, data.guru_a_user)
            )
            headers_siswa = _auth(
                await issue_session_token(session_factory, data.siswa_a_user)
            )
            headers_ortu = _auth(
                await issue_session_token(session_factory, data.ortu_a_user)
            )

            # 1. Guru membuat materi dan tugas lewat REST.
            res_materi = await client.post(
                "/api/materi",
                headers=headers_guru,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "kelas_id": data.kelas_a,
                    "judul": "Materi E2E",
                    "deskripsi": "Materi alur inti",
                },
            )
            assert res_materi.status_code in (200, 201), res_materi.text
            materi_id = res_materi.json()["id"]

            res_tugas = await client.post(
                "/api/tugas",
                headers=headers_guru,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "kelas_id": data.kelas_a,
                    "judul": "Tugas E2E",
                    "deadline": (now_local() + timedelta(days=2)).isoformat(),
                },
            )
            assert res_tugas.status_code in (200, 201), res_tugas.text
            tugas_id = res_tugas.json()["id"]

            # 2. Siswa di kelas tersebut melihat materi dan tugas.
            res = await client.get("/api/materi", headers=headers_siswa)
            assert res.status_code == 200, res.text
            assert materi_id in [row["id"] for row in _data(res.json())]

            res = await client.get(f"/api/tugas/{tugas_id}", headers=headers_siswa)
            assert res.status_code == 200, res.text
            assert res.json()["judul"] == "Tugas E2E"

            # 3. Siswa mengumpulkan tanpa `file_jawaban` (default kosong).
            res_kumpul = await client.post(
                "/api/pengumpulan-tugas",
                headers=headers_siswa,
                json={
                    "tugas_id": tugas_id,
                    "siswa_id": data.siswa_a,
                    "waktu_kumpul": now_local().isoformat(),
                    "status": "dikumpulkan",
                },
            )
            assert res_kumpul.status_code in (200, 201), res_kumpul.text

            async with session_factory() as session:
                row = await session.scalar(
                    select(PengumpulanTugas).where(
                        PengumpulanTugas.tugas_id == tugas_id,
                        PengumpulanTugas.siswa_id == data.siswa_a,
                    )
                )
                assert row is not None
                assert row.status == "dikumpulkan"
                assert row.file_jawaban == ""
                pengumpulan_id = row.id

            # 4. Guru memberi nilai + catatan lewat endpoint penilaian.
            res_nilai_tugas = await client.patch(
                f"/api/pengumpulan-tugas/{pengumpulan_id}/nilai",
                headers=headers_guru,
                json={"nilai": 90, "catatan_guru": "Kerja bagus"},
            )
            assert res_nilai_tugas.status_code == 200, res_nilai_tugas.text
            body = res_nilai_tugas.json()
            assert body["status"] == "dinilai"
            assert Decimal(str(body["nilai"])) == Decimal("90")
            assert body["catatan_guru"] == "Kerja bagus"

            # 5. Siswa melihat nilai tugas dan nilai semester.
            res = await client.get(f"/api/tugas/{tugas_id}", headers=headers_siswa)
            assert res.status_code == 200, res.text
            pengumpulan = res.json()["pengumpulanTugas"]
            assert len(pengumpulan) == 1
            assert pengumpulan[0]["status"] == "dinilai"
            assert Decimal(str(pengumpulan[0]["nilai"])) == Decimal("90")

            res_nilai_semester = await client.post(
                "/api/nilai-semester",
                headers=headers_guru,
                json={
                    "siswa_id": data.siswa_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "guru_id": data.guru_a,
                    "kelas_id": data.kelas_a,
                    "tahun_ajaran_id": data.ta,
                    "semester": "ganjil",
                    "nilai": 90,
                    "status_lulus": "lulus",
                },
            )
            assert res_nilai_semester.status_code in (200, 201), (
                res_nilai_semester.text
            )
            nilai_baru = res_nilai_semester.json()
            assert nilai_baru["status_lulus"] == "lulus"

            res = await client.get("/api/nilai-semester", headers=headers_siswa)
            assert res.status_code == 200, res.text
            rows = _data(res.json())
            assert any(
                row["mata_pelajaran_id"] == data.mapel_1
                and Decimal(str(row["nilai"])) == Decimal("90")
                and row["status_lulus"] == "lulus"
                for row in rows
            )

            # Status kelulusan dapat diubah kembali menjadi belum ditentukan.
            res_patch = await client.patch(
                f"/api/nilai-semester/{nilai_baru['id']}",
                headers=headers_guru,
                json={
                    "siswa_id": data.siswa_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "guru_id": data.guru_a,
                    "kelas_id": data.kelas_a,
                    "tahun_ajaran_id": data.ta,
                    "semester": "ganjil",
                    "nilai": 90,
                    "status_lulus": None,
                },
            )
            assert res_patch.status_code == 200, res_patch.text
            assert res_patch.json()["status_lulus"] is None

            # 6. Orang tua melihat nilai anak yang tertaut.
            res = await client.get(
                f"/api/nilai-semester?siswa_id={data.siswa_a}",
                headers=headers_ortu,
            )
            assert res.status_code == 200, res.text
            assert any(
                row["mata_pelajaran_id"] == data.mapel_1
                for row in _data(res.json())
            )

    asyncio.run(scenario())


def test_absensi_guru_hanya_jadwal_miliknya_dan_idempoten() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            headers_a = _auth(
                await issue_session_token(session_factory, data.guru_a_user)
            )
            headers_b = _auth(
                await issue_session_token(session_factory, data.guru_b_user)
            )
            tanggal = "2026-12-01"

            # Siswa ganda dalam satu kiriman ditolak.
            res = await client.post(
                "/api/absensi/bulk",
                headers=headers_a,
                json={
                    "jadwal_id": data.jadwal_a,
                    "tanggal": tanggal,
                    "items": [
                        {"siswa_id": data.siswa_a, "status_kehadiran": "hadir"},
                        {"siswa_id": data.siswa_a, "status_kehadiran": "sakit"},
                    ],
                },
            )
            assert res.status_code == 422, res.text

            body = {
                "jadwal_id": data.jadwal_a,
                "tanggal": tanggal,
                "items": [{"siswa_id": data.siswa_a, "status_kehadiran": "hadir"}],
            }
            res = await client.post(
                "/api/absensi/bulk", headers=headers_a, json=body
            )
            assert res.status_code == 201, res.text
            absensi_id = res.json()[0]["id"]

            # Simpan ulang memperbarui baris yang sama, bukan membuat duplikat.
            body["items"][0]["status_kehadiran"] = "izin"
            res = await client.post(
                "/api/absensi/bulk", headers=headers_a, json=body
            )
            assert res.status_code == 201, res.text
            assert res.json()[0]["id"] == absensi_id

            # Guru A tidak boleh mengisi absensi pada jadwal guru B.
            res = await client.post(
                "/api/absensi/bulk",
                headers=headers_a,
                json={
                    "jadwal_id": data.jadwal_b,
                    "tanggal": tanggal,
                    "items": [
                        {"siswa_id": data.siswa_b, "status_kehadiran": "hadir"}
                    ],
                },
            )
            assert res.status_code == 403, res.text

            # Siswa dari kelas lain ditolak.
            res = await client.post(
                "/api/absensi/bulk",
                headers=headers_a,
                json={
                    "jadwal_id": data.jadwal_a,
                    "tanggal": tanggal,
                    "items": [
                        {"siswa_id": data.siswa_b, "status_kehadiran": "hadir"}
                    ],
                },
            )
            assert res.status_code == 422, res.text

            # Guru B tidak boleh membaca absensi jadwal guru A.
            res = await client.get(
                f"/api/absensi?jadwal_id={data.jadwal_a}", headers=headers_b
            )
            assert res.status_code == 403, res.text

            # Daftar tanpa filter hanya berisi jadwal milik guru B (kosong).
            res = await client.get("/api/absensi", headers=headers_b)
            assert res.status_code == 200, res.text
            assert _data(res.json()) == []

            # Guru B tidak boleh mengubah atau menghapus absensi guru A.
            res = await client.put(
                f"/api/absensi/{absensi_id}",
                headers=headers_b,
                json={
                    "jadwal_id": data.jadwal_a,
                    "siswa_id": data.siswa_a,
                    "guru_id": data.guru_a,
                    "tanggal": tanggal,
                    "status_kehadiran": "alpa",
                },
            )
            assert res.status_code == 403, res.text

            res = await client.delete(
                f"/api/absensi/{absensi_id}", headers=headers_b
            )
            assert res.status_code == 403, res.text

            # Guru A melihat data miliknya dan bisa menghapusnya.
            res = await client.get(
                f"/api/absensi?jadwal_id={data.jadwal_a}", headers=headers_a
            )
            assert res.status_code == 200, res.text
            rows = _data(res.json())
            assert [row["id"] for row in rows] == [absensi_id]
            assert rows[0]["status_kehadiran"] == "izin"

            res = await client.delete(
                f"/api/absensi/{absensi_id}", headers=headers_a
            )
            assert res.status_code == 200, res.text

    asyncio.run(scenario())


def test_bank_soal_guru_pemilik_dan_siswa_kelas_12(
    monkeypatch, tmp_path
) -> None:
    async def scenario() -> None:
        monkeypatch.setattr(settings, "upload_dir", str(tmp_path))

        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            kelas_12 = await add_kelas(session_factory, data.ta, "12-A", 12)

            # Jadikan siswa A sebagai siswa kelas 12.
            async with session_factory() as session:
                siswa = await session.get(Siswa, data.siswa_a)
                assert siswa is not None
                siswa.kelas_id = kelas_12
                await session.commit()

            headers_a = _auth(
                await issue_session_token(session_factory, data.guru_a_user)
            )
            headers_b = _auth(
                await issue_session_token(session_factory, data.guru_b_user)
            )
            headers_siswa_12 = _auth(
                await issue_session_token(session_factory, data.siswa_a_user)
            )
            headers_siswa_11 = _auth(
                await issue_session_token(session_factory, data.siswa_b_user)
            )

            # Guru A membuat bank soal (berkas menyusul lewat endpoint upload).
            res = await client.post(
                "/api/bank-soal",
                headers=headers_a,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "judul": "Soal SNBT Penalaran Umum",
                    "deskripsi": "Paket latihan 1",
                },
            )
            assert res.status_code == 201, res.text
            bank_soal = res.json()
            bank_soal_id = bank_soal["id"]
            assert bank_soal["file_path"] is None
            assert bank_soal["guru_id"] == data.guru_a

            # Guru A melihat daftar miliknya; guru B tidak.
            res = await client.get("/api/bank-soal", headers=headers_a)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [bank_soal_id]

            res = await client.get("/api/bank-soal", headers=headers_b)
            assert res.status_code == 200, res.text
            assert _data(res.json()) == []

            # Guru B tidak boleh mengubah, mengunggah, atau menghapus.
            res = await client.patch(
                f"/api/bank-soal/{bank_soal_id}",
                headers=headers_b,
                json={
                    "guru_id": data.guru_b,
                    "mata_pelajaran_id": data.mapel_1,
                    "judul": "Diubah guru lain",
                    "deskripsi": "Tidak boleh",
                },
            )
            assert res.status_code == 403, res.text

            res = await client.post(
                f"/api/bank-soal/{bank_soal_id}/upload",
                headers=headers_b,
                files={
                    "file": ("soal.pdf", b"%PDF-1.4 guru b", "application/pdf")
                },
            )
            assert res.status_code == 403, res.text

            res = await client.delete(
                f"/api/bank-soal/{bank_soal_id}", headers=headers_b
            )
            assert res.status_code == 403, res.text

            # Siswa kelas 11 ditolak sejak daftar.
            res = await client.get("/api/bank-soal", headers=headers_siswa_11)
            assert res.status_code == 403, res.text
            res = await client.get(
                f"/api/bank-soal/{bank_soal_id}", headers=headers_siswa_11
            )
            assert res.status_code == 403, res.text

            # Selain PDF ditolak.
            res = await client.post(
                f"/api/bank-soal/{bank_soal_id}/upload",
                headers=headers_a,
                files={"file": ("soal.txt", b"bukan pdf", "text/plain")},
            )
            assert res.status_code == 422, res.text

            # Guru A mengunggah PDF.
            res = await client.post(
                f"/api/bank-soal/{bank_soal_id}/upload",
                headers=headers_a,
                files={
                    "file": ("soal.pdf", b"%PDF-1.4 isi soal", "application/pdf")
                },
            )
            assert res.status_code == 200, res.text
            bank_soal = res.json()
            file_path = bank_soal["file_path"]
            assert file_path.startswith("/api/uploads/bank-soal/")
            assert bank_soal["file_name"] == "soal.pdf"

            # Siswa kelas 12 dapat melihat daftar dan detail.
            res = await client.get("/api/bank-soal", headers=headers_siswa_12)
            assert res.status_code == 200, res.text
            assert [row["id"] for row in _data(res.json())] == [bank_soal_id]

            res = await client.get(
                f"/api/bank-soal/{bank_soal_id}", headers=headers_siswa_12
            )
            assert res.status_code == 200, res.text

            # Unduh: kelas 12 dan guru pemilik boleh, kelas 11/guru lain tidak.
            res = await client.get(file_path, headers=headers_siswa_12)
            assert res.status_code == 200, res.text
            assert res.content.startswith(b"%PDF")

            res = await client.get(file_path, headers=headers_siswa_11)
            assert res.status_code == 403, res.text

            res = await client.get(file_path, headers=headers_b)
            assert res.status_code == 403, res.text

            res = await client.get(file_path, headers=headers_a)
            assert res.status_code == 200, res.text

            # Guru A menghapus bank soal miliknya.
            res = await client.delete(
                f"/api/bank-soal/{bank_soal_id}", headers=headers_a
            )
            assert res.status_code == 200, res.text

    asyncio.run(scenario())


def test_orang_tua_checkout_midtrans_hanya_untuk_anak_tertaut(monkeypatch) -> None:
    panggilan: dict = {}

    async def fake_snap(**kwargs):
        panggilan.update(kwargs)
        return {
            "token": "snap-token-123",
            "redirect_url": (
                "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-123"
            ),
        }

    monkeypatch.setattr("app.api.buat_transaksi_snap", fake_snap)

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a, nominal=250000
            )
            tagihan_b = await _add_tagihan(
                session_factory,
                siswa_id=data.siswa_a,
                jenis="buku",
                nominal=300000,
            )
            tagihan_anak_lain = await _add_tagihan(
                session_factory, siswa_id=data.siswa_b, nominal=100000
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_a, tagihan_b]},
            )
            assert res.status_code == 201, res.text
            body = res.json()
            assert body["gross_amount"] == 550000
            assert body["tagihan_ids"] == [tagihan_a, tagihan_b]
            assert body["transaction_status"] == "pending"
            assert body["snap_redirect_url"].endswith("snap-token-123")
            assert body["orang_tua_id"] == data.ortu_a
            assert panggilan["order_id"] == body["order_id"]
            assert panggilan["gross_amount"] == 550000
            assert len(panggilan["item_details"]) == 2

            # Anak orang tua lain tidak boleh ikut dibayar.
            res_lain = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_anak_lain]},
            )
            assert res_lain.status_code == 403, res_lain.text

            # Tagihan yang sudah lunas tidak bisa dibayar lagi.
            async with session_factory() as session:
                lunas = await session.get(Tagihan, tagihan_b)
                assert lunas is not None
                lunas.status = "lunas"
                lunas.paid_at = now_local()
                await session.commit()

            res_lunas = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_a, tagihan_b]},
            )
            assert res_lunas.status_code == 422, res_lunas.text

            # Siswa/guru tidak boleh memakai endpoint checkout orang tua.
            token_siswa = await issue_session_token(
                session_factory, data.siswa_a_user
            )
            res_siswa = await client.post(
                "/api/pembayaran/checkout",
                headers=_auth(token_siswa),
                json={"tagihan_ids": [tagihan_a]},
            )
            assert res_siswa.status_code == 403, res_siswa.text

    asyncio.run(scenario())


def test_webhook_midtrans_melunasi_semua_tagihan_dalam_checkout(monkeypatch) -> None:
    async def fake_snap(**kwargs):
        return {
            "token": "snap-token-456",
            "redirect_url": (
                "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-456"
            ),
        }

    monkeypatch.setattr("app.api.buat_transaksi_snap", fake_snap)
    monkeypatch.setattr(settings, "midtrans_server_key", "server-key-test")

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a, nominal=250000
            )
            tagihan_b = await _add_tagihan(
                session_factory,
                siswa_id=data.siswa_a,
                jenis="buku",
                nominal=300000,
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_a, tagihan_b]},
            )
            assert res.status_code == 201, res.text
            order_id = res.json()["order_id"]

            gross_amount = "550000.00"
            payload = {
                "order_id": order_id,
                "status_code": "200",
                "gross_amount": gross_amount,
                "signature_key": signature_key(
                    order_id, "200", gross_amount
                ),
                "transaction_id": "midtrans-tx-1",
                "payment_type": "qris",
                "transaction_status": "settlement",
                "fraud_status": "accept",
            }

            res_webhook = await client.post(
                "/api/pembayaran/webhook", json=payload
            )
            assert res_webhook.status_code == 200, res_webhook.text

            async with session_factory() as session:
                transaksi = await session.scalar(
                    select(TransaksiPembayaran).where(
                        TransaksiPembayaran.order_id == order_id
                    )
                )
                assert transaksi is not None
                assert transaksi.transaction_status == "settlement"
                assert transaksi.payment_type == "qris"
                assert transaksi.paid_at is not None

                for tagihan_id in (tagihan_a, tagihan_b):
                    tagihan = await session.get(Tagihan, tagihan_id)
                    assert tagihan is not None
                    assert tagihan.status == "lunas"
                    assert tagihan.paid_at is not None

            # Signature salah ditolak dan tidak mengubah data.
            payload_salah = {**payload, "signature_key": "tidak-valid"}
            res_salah = await client.post(
                "/api/pembayaran/webhook", json=payload_salah
            )
            assert res_salah.status_code == 403, res_salah.text

    asyncio.run(scenario())


def test_pembayaran_config_hanya_orang_tua_dan_tanpa_server_key(monkeypatch) -> None:
    monkeypatch.setattr(settings, "midtrans_server_key", "server-key-rahasia")
    monkeypatch.setattr(settings, "midtrans_client_key", "client-key-publik")
    monkeypatch.setattr(settings, "midtrans_is_production", False)

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.ortu_a_user)

            res = await client.get(
                "/api/pembayaran/config", headers=_auth(token)
            )
            assert res.status_code == 200, res.text
            body = res.json()
            assert body["enabled"] is True
            assert body["client_key"] == "client-key-publik"
            assert body["is_production"] is False
            assert body["finish_redirect_url"].endswith("/pembayaran/selesai")
            assert "server_key" not in body
            assert "server-key-rahasia" not in res.text

            token_siswa = await issue_session_token(
                session_factory, data.siswa_a_user
            )
            res_siswa = await client.get(
                "/api/pembayaran/config", headers=_auth(token_siswa)
            )
            assert res_siswa.status_code == 403, res_siswa.text

            # Tanpa server key, pembayaran online nonaktif dan client key kosong.
            monkeypatch.setattr(settings, "midtrans_server_key", "")
            res_off = await client.get(
                "/api/pembayaran/config", headers=_auth(token)
            )
            assert res_off.status_code == 200, res_off.text
            assert res_off.json()["enabled"] is False
            assert res_off.json()["client_key"] == ""

    asyncio.run(scenario())


def test_checkout_memakai_ulang_transaksi_pending(monkeypatch) -> None:
    panggilan = {"snap": 0}

    async def fake_snap(**kwargs):
        panggilan["snap"] += 1
        return {
            "token": "snap-token-reuse",
            "redirect_url": (
                "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-reuse"
            ),
        }

    monkeypatch.setattr("app.api.buat_transaksi_snap", fake_snap)

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a, nominal=250000
            )
            tagihan_b = await _add_tagihan(
                session_factory,
                siswa_id=data.siswa_a,
                jenis="buku",
                nominal=300000,
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)
            payload = {"tagihan_ids": [tagihan_a, tagihan_b]}

            res_pertama = await client.post(
                "/api/pembayaran/checkout", headers=headers, json=payload
            )
            assert res_pertama.status_code == 201, res_pertama.text

            res_kedua = await client.post(
                "/api/pembayaran/checkout", headers=headers, json=payload
            )
            assert res_kedua.status_code == 200, res_kedua.text
            assert res_kedua.json()["id"] == res_pertama.json()["id"]
            assert res_kedua.json()["order_id"] == res_pertama.json()["order_id"]
            assert panggilan["snap"] == 1

            # Pilihan tagihan berbeda tetap membuat transaksi baru.
            res_beda = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_a]},
            )
            assert res_beda.status_code == 201, res_beda.text
            assert res_beda.json()["id"] != res_pertama.json()["id"]
            assert panggilan["snap"] == 2

    asyncio.run(scenario())


def test_webhook_midtrans_menolak_nominal_tidak_sesuai(monkeypatch) -> None:
    async def fake_snap(**kwargs):
        return {
            "token": "snap-token-nominal",
            "redirect_url": (
                "https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-nominal"
            ),
        }

    monkeypatch.setattr("app.api.buat_transaksi_snap", fake_snap)
    monkeypatch.setattr(settings, "midtrans_server_key", "server-key-test")

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tagihan_a = await _add_tagihan(
                session_factory, siswa_id=data.siswa_a, nominal=250000
            )
            token = await issue_session_token(session_factory, data.ortu_a_user)
            headers = _auth(token)

            res = await client.post(
                "/api/pembayaran/checkout",
                headers=headers,
                json={"tagihan_ids": [tagihan_a]},
            )
            assert res.status_code == 201, res.text
            order_id = res.json()["order_id"]

            nominal_salah = "1000.00"
            payload = {
                "order_id": order_id,
                "status_code": "200",
                "gross_amount": nominal_salah,
                "signature_key": signature_key(
                    order_id, "200", nominal_salah
                ),
                "transaction_status": "settlement",
                "fraud_status": "accept",
            }

            res_webhook = await client.post(
                "/api/pembayaran/webhook", json=payload
            )
            assert res_webhook.status_code == 403, res_webhook.text

            async with session_factory() as session:
                tagihan = await session.get(Tagihan, tagihan_a)
                assert tagihan is not None
                assert tagihan.status == "belum"

    asyncio.run(scenario())


def test_rest_tugas_dan_pengumpulan_menormalkan_datetime_utc_aware() -> None:
    """Deadline ISO UTC dari mobile tidak boleh gagal disimpan ke timestamp naive."""

    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            headers_guru = _auth(
                await issue_session_token(session_factory, data.guru_a_user)
            )
            deadline = datetime.now(timezone.utc) + timedelta(days=2)

            res_tugas = await client.post(
                "/api/tugas",
                headers=headers_guru,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "kelas_id": data.kelas_a,
                    "judul": "Tugas UTC",
                    "deskripsi": "Deadline dari mobile",
                    "deadline": deadline.isoformat(),
                },
            )
            assert res_tugas.status_code == 201, res_tugas.text
            tugas_id = res_tugas.json()["id"]

            async with session_factory() as session:
                row = await session.get(Tugas, tugas_id)
                assert row is not None
                assert row.deadline.tzinfo is None

            deadline_baru = deadline + timedelta(days=1)
            res_patch = await client.patch(
                f"/api/tugas/{tugas_id}",
                headers=headers_guru,
                json={
                    "guru_id": data.guru_a,
                    "mata_pelajaran_id": data.mapel_1,
                    "kelas_id": data.kelas_a,
                    "judul": "Tugas UTC Diubah",
                    "deadline": deadline_baru.isoformat(),
                },
            )
            assert res_patch.status_code == 200, res_patch.text
            assert res_patch.json()["judul"] == "Tugas UTC Diubah"

            waktu_kumpul = datetime.now(timezone.utc) - timedelta(minutes=5)
            res_kumpul = await client.post(
                "/api/pengumpulan-tugas",
                headers=headers_guru,
                json={
                    "tugas_id": tugas_id,
                    "siswa_id": data.siswa_a,
                    "file_jawaban": "",
                    "waktu_kumpul": waktu_kumpul.isoformat(),
                    "status": "dikumpulkan",
                },
            )
            assert res_kumpul.status_code == 200, res_kumpul.text

            async with session_factory() as session:
                row = await session.scalar(
                    select(PengumpulanTugas).where(
                        PengumpulanTugas.tugas_id == tugas_id,
                        PengumpulanTugas.siswa_id == data.siswa_a,
                    )
                )
                assert row is not None
                assert row.waktu_kumpul.tzinfo is None
                pengumpulan_id = row.id

            res_update = await client.patch(
                f"/api/pengumpulan-tugas/{pengumpulan_id}",
                headers=headers_guru,
                json={
                    "tugas_id": tugas_id,
                    "siswa_id": data.siswa_a,
                    "file_jawaban": "",
                    "waktu_kumpul": waktu_kumpul.isoformat(),
                    "status": "dinilai",
                    "nilai": 88,
                    "dinilai_at": datetime.now(timezone.utc).isoformat(),
                },
            )
            assert res_update.status_code == 200, res_update.text

    asyncio.run(scenario())


def test_rest_tagihan_menolak_format_periode_tidak_valid() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            admin_user = await create_user(
                session_factory, name="Admin", email="admin@test", role="admin"
            )
            headers = _auth(
                await issue_session_token(session_factory, admin_user)
            )

            res = await client.post(
                "/api/tagihan",
                headers=headers,
                json={
                    "siswa_id": data.siswa_a,
                    "jenis": "buku",
                    "periode": "2024/2026",
                },
            )
            assert res.status_code == 422, res.text

    asyncio.run(scenario())
