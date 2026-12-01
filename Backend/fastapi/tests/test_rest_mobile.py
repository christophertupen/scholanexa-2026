"""Test otorisasi REST mobile (siswa/orang tua) dan unggah berkas fisik."""

import asyncio
from datetime import date, timedelta
from decimal import Decimal

from sqlalchemy import select

from app.config import settings
from app.models import (
    Absensi,
    Jadwal,
    Materi,
    NilaiSemester,
    PengumpulanTugas,
    Tagihan,
    Tugas,
)
from app.utils import now_local
from tests.test_graphql import issue_session_token
from tests.test_graphql_queries import build_scenario, gql_ctx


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
            assert res_tagihan.status_code == 403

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
