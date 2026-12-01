"""Test mutation GraphQL nilai semester, tugas, dan penilaian tugas.

Memakai database `scholanexa_test` terpisah. Fokus tes: riwayat nilai,
batas nilai, kepemilikan guru, role, atomisitas transaksi, deadline, dan
penilaian pengumpulan tugas.
"""

import asyncio
from datetime import timedelta
from decimal import Decimal

from sqlalchemy import delete, select, text

from app.models import (
    NilaiSemester,
    NilaiSemesterRiwayat,
    PengumpulanTugas,
    Siswa,
    Tugas,
)
from app.utils import now_local
from tests.test_graphql import create_user, gql_post, issue_session_token
from tests.test_graphql_queries import (
    add_mapel,
    add_siswa,
    build_scenario,
    gql_ctx,
)


def _error_code(body: dict) -> str | None:
    errors = body.get("errors")

    if not errors:
        return None

    return errors[0].get("extensions", {}).get("code")


async def _fetch_all(session_factory, model):
    async with session_factory() as session:
        return (await session.execute(select(model))).scalars().all()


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
            deskripsi="Deskripsi tugas",
            file_path="/uploads/tugas/contoh.pdf",
            file_name="contoh.pdf",
            deadline=deadline,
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
    file_jawaban: str = "/uploads/jawaban/contoh.pdf",
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = PengumpulanTugas(
            tugas_id=tugas_id,
            siswa_id=siswa_id,
            file_jawaban=file_jawaban,
            file_name="contoh.pdf",
            waktu_kumpul=now,
            status="dikumpulkan",
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


def _mutation_nilai(
    data,
    *,
    nilai: float,
    semester: str = "ganjil",
    catatan: str | None = "Bagus",
    status_lulus: str | None = None,
    siswa_id: int | None = None,
    mata_pelajaran_id: int | None = None,
) -> str:
    siswa = siswa_id if siswa_id is not None else data.siswa_a
    mapel = mata_pelajaran_id if mata_pelajaran_id is not None else data.mapel_1
    catatan_arg = "null" if catatan is None else f'"{catatan}"'
    status_arg = "null" if status_lulus is None else f'"{status_lulus}"'

    return f"""
    mutation {{
      simpanNilaiSemester(
        siswaId: {siswa},
        mataPelajaranId: {mapel},
        tahunAjaranId: {data.ta},
        semester: "{semester}",
        nilai: {nilai},
        catatanGuru: {catatan_arg},
        statusLulus: {status_arg}
      ) {{
        id siswaId mataPelajaranId guruId kelasId tahunAjaranId
        semester nilai catatanGuru statusLulus
      }}
    }}
    """


def test_simpan_nilai_membuat_lalu_mengubah_dan_riwayat_bertambah() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.guru_a_user)

            _, body_baru = await gql_post(
                client, _mutation_nilai(data, nilai=85.5), token
            )
            assert "errors" not in body_baru, body_baru
            nilai_baru = body_baru["data"]["simpanNilaiSemester"]
            assert nilai_baru["siswaId"] == data.siswa_a
            assert nilai_baru["guruId"] == data.guru_a
            assert nilai_baru["kelasId"] == data.kelas_a
            assert nilai_baru["semester"] == "ganjil"
            assert nilai_baru["nilai"] == 85.5

            rows = await _fetch_all(session_factory, NilaiSemester)
            assert len(rows) == 1
            riwayat = await _fetch_all(session_factory, NilaiSemesterRiwayat)
            assert len(riwayat) == 1
            assert riwayat[0].aksi == "dibuat"
            assert riwayat[0].diubah_oleh == data.guru_a_user
            assert riwayat[0].perubahan["data"]["lama"] is None
            assert riwayat[0].perubahan["data"]["baru"]["nilai"] == "85.50"
            assert riwayat[0].perubahan["data"]["baru"]["guru_id"] == data.guru_a

            _, body_ubah = await gql_post(
                client,
                _mutation_nilai(
                    data,
                    nilai=90,
                    catatan="Sangat bagus",
                    status_lulus="lulus",
                ),
                token,
            )
            assert "errors" not in body_ubah, body_ubah
            nilai_ubah = body_ubah["data"]["simpanNilaiSemester"]
            assert nilai_ubah["id"] == nilai_baru["id"]
            assert nilai_ubah["nilai"] == 90.0
            assert nilai_ubah["catatanGuru"] == "Sangat bagus"
            assert nilai_ubah["statusLulus"] == "lulus"

            rows = await _fetch_all(session_factory, NilaiSemester)
            assert len(rows) == 1
            riwayat = await _fetch_all(session_factory, NilaiSemesterRiwayat)
            assert len(riwayat) == 2
            assert riwayat[1].aksi == "diubah"
            perubahan = riwayat[1].perubahan
            assert perubahan["nilai"] == {"lama": "85.50", "baru": "90.00"}
            assert perubahan["catatan_guru"] == {
                "lama": "Bagus",
                "baru": "Sangat bagus",
            }
            assert perubahan["status_lulus"] == {"lama": None, "baru": "lulus"}

    asyncio.run(scenario())


def test_simpan_nilai_di_luar_rentang_ditolak() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.guru_a_user)

            for nilai in (101, -1):
                _, body = await gql_post(
                    client, _mutation_nilai(data, nilai=nilai), token
                )
                assert _error_code(body) == "BAD_USER_INPUT", body

            assert await _fetch_all(session_factory, NilaiSemester) == []

    asyncio.run(scenario())


def test_guru_mapel_atau_kelas_lain_forbidden() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            mapel_3 = await add_mapel(session_factory, "FIS-01", "Fisika")
            token_guru_b = await issue_session_token(
                session_factory, data.guru_b_user
            )

            # Guru B mengajar kelas B; menilai siswa A di kelas A ditolak.
            _, body_kelas = await gql_post(
                client, _mutation_nilai(data, nilai=80), token_guru_b
            )
            assert _error_code(body_kelas) == "FORBIDDEN", body_kelas

            # Guru A tidak mengajar mapel Fisika pada kelas A.
            token_guru_a = await issue_session_token(
                session_factory, data.guru_a_user
            )
            _, body_mapel = await gql_post(
                client,
                _mutation_nilai(
                    data, nilai=80, mata_pelajaran_id=mapel_3
                ),
                token_guru_a,
            )
            assert _error_code(body_mapel) == "FORBIDDEN", body_mapel

            # Guru A mengajar mapel 1, tetapi siswa B ada di kelas B.
            _, body_siswa = await gql_post(
                client,
                _mutation_nilai(data, nilai=80, siswa_id=data.siswa_b),
                token_guru_a,
            )
            assert _error_code(body_siswa) == "FORBIDDEN", body_siswa

            assert await _fetch_all(session_factory, NilaiSemester) == []

    asyncio.run(scenario())


def test_role_siswa_orang_tua_dan_tanpa_token_ditolak() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            mutation = _mutation_nilai(data, nilai=80)

            for user_id in (data.siswa_a_user, data.ortu_a_user):
                token = await issue_session_token(session_factory, user_id)
                _, body = await gql_post(client, mutation, token)
                assert _error_code(body) == "FORBIDDEN", body

            _, body_tanpa_token = await gql_post(client, mutation)
            assert _error_code(body_tanpa_token) == "UNAUTHENTICATED", body_tanpa_token

    asyncio.run(scenario())


def test_riwayat_gagal_maka_nilai_tidak_tersimpan(monkeypatch) -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.guru_a_user)

            def gagal_riwayat(*args, **kwargs):
                raise RuntimeError("simulasi riwayat gagal")

            monkeypatch.setattr("app.gql.mutations._tambah_riwayat", gagal_riwayat)

            _, body = await gql_post(
                client, _mutation_nilai(data, nilai=80), token
            )
            assert body.get("errors"), body
            assert await _fetch_all(session_factory, NilaiSemester) == []
            assert await _fetch_all(session_factory, NilaiSemesterRiwayat) == []

    asyncio.run(scenario())


def test_tugas_pemilik_berhasil_guru_lain_dan_deadline_ditolak() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token_a = await issue_session_token(session_factory, data.guru_a_user)
            token_b = await issue_session_token(session_factory, data.guru_b_user)
            deadline = (now_local() + timedelta(days=2)).isoformat()

            _, body_buat = await gql_post(
                client,
                f"""
                mutation {{
                  buatTugas(
                    mataPelajaranId: {data.mapel_1},
                    kelasId: {data.kelas_a},
                    judul: "Tugas Matematika",
                    deskripsi: "Kerjakan latihan",
                    deadline: "{deadline}"
                  ) {{ id guruId mataPelajaranId kelasId judul deadline }}
                }}
                """,
                token_a,
            )
            assert "errors" not in body_buat, body_buat
            tugas = body_buat["data"]["buatTugas"]
            assert tugas["guruId"] == data.guru_a
            assert tugas["kelasId"] == data.kelas_a

            # Guru B tidak boleh mengubah/menghapus tugas guru A.
            _, body_ubah_lain = await gql_post(
                client,
                f'mutation {{ ubahTugas(tugasId: {tugas["id"]}, judul: "Diubah") {{ id }} }}',
                token_b,
            )
            assert _error_code(body_ubah_lain) == "FORBIDDEN", body_ubah_lain

            _, body_hapus_lain = await gql_post(
                client,
                f"mutation {{ hapusTugas(tugasId: {tugas['id']}) {{ id dihapus }} }}",
                token_b,
            )
            assert _error_code(body_hapus_lain) == "FORBIDDEN", body_hapus_lain

            # Deadline lampau ditolak saat buat dan ubah.
            deadline_lampau = (now_local() - timedelta(days=1)).isoformat()
            _, body_buat_lampau = await gql_post(
                client,
                f"""
                mutation {{
                  buatTugas(
                    mataPelajaranId: {data.mapel_1},
                    kelasId: {data.kelas_a},
                    judul: "Tugas Lampau",
                    deadline: "{deadline_lampau}"
                  ) {{ id }}
                }}
                """,
                token_a,
            )
            assert _error_code(body_buat_lampau) == "BAD_USER_INPUT", body_buat_lampau

            _, body_ubah_lampau = await gql_post(
                client,
                f'mutation {{ ubahTugas(tugasId: {tugas["id"]}, deadline: "{deadline_lampau}") {{ id }} }}',
                token_a,
            )
            assert _error_code(body_ubah_lampau) == "BAD_USER_INPUT", body_ubah_lampau

            # Guru A tidak boleh membuat tugas untuk kelas yang tidak diajar.
            _, body_kelas_lain = await gql_post(
                client,
                f"""
                mutation {{
                  buatTugas(
                    mataPelajaranId: {data.mapel_1},
                    kelasId: {data.kelas_b},
                    judul: "Tugas Kelas Lain",
                    deadline: "{deadline}"
                  ) {{ id }}
                }}
                """,
                token_a,
            )
            assert _error_code(body_kelas_lain) == "FORBIDDEN", body_kelas_lain

            # Pemilik dapat mengubah dan menghapus tugasnya.
            _, body_ubah = await gql_post(
                client,
                f'mutation {{ ubahTugas(tugasId: {tugas["id"]}, judul: "Tugas Diperbarui") {{ id judul }} }}',
                token_a,
            )
            assert "errors" not in body_ubah, body_ubah
            assert body_ubah["data"]["ubahTugas"]["judul"] == "Tugas Diperbarui"

            _, body_hapus = await gql_post(
                client,
                f"mutation {{ hapusTugas(tugasId: {tugas['id']}) {{ id dihapus }} }}",
                token_a,
            )
            assert "errors" not in body_hapus, body_hapus
            assert body_hapus["data"]["hapusTugas"] == {
                "id": tugas["id"],
                "dihapus": True,
            }
            assert await _fetch_all(session_factory, Tugas) == []

    asyncio.run(scenario())


def test_beri_nilai_tugas_kepemilikan_dan_batas_nilai() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            tugas_id = await _add_tugas(
                session_factory,
                guru_id=data.guru_a,
                mata_pelajaran_id=data.mapel_1,
                kelas_id=data.kelas_a,
                judul="Tugas 1",
                deadline=now_local() + timedelta(days=1),
            )
            pengumpulan_id = await _add_pengumpulan(
                session_factory,
                tugas_id=tugas_id,
                siswa_id=data.siswa_a,
            )
            token_a = await issue_session_token(session_factory, data.guru_a_user)
            token_b = await issue_session_token(session_factory, data.guru_b_user)

            _, body_lain = await gql_post(
                client,
                f"mutation {{ beriNilaiTugas(pengumpulanId: {pengumpulan_id}, nilai: 80) {{ id }} }}",
                token_b,
            )
            assert _error_code(body_lain) == "FORBIDDEN", body_lain

            for nilai in (101, -1):
                _, body_salah = await gql_post(
                    client,
                    f"mutation {{ beriNilaiTugas(pengumpulanId: {pengumpulan_id}, nilai: {nilai}) {{ id }} }}",
                    token_a,
                )
                assert _error_code(body_salah) == "BAD_USER_INPUT", body_salah

            _, body_ok = await gql_post(
                client,
                f"""
                mutation {{
                  beriNilaiTugas(
                    pengumpulanId: {pengumpulan_id},
                    nilai: 88.5,
                    catatanGuru: "Kerja bagus"
                  ) {{ id nilai catatanGuru status dinilaiOleh dinilaiAt }}
                }}
                """,
                token_a,
            )
            assert "errors" not in body_ok, body_ok
            hasil = body_ok["data"]["beriNilaiTugas"]
            assert hasil["nilai"] == 88.5
            assert hasil["catatanGuru"] == "Kerja bagus"
            assert hasil["status"] == "dinilai"
            assert hasil["dinilaiOleh"] == data.guru_a_user
            assert hasil["dinilaiAt"] is not None

            async with session_factory() as session:
                row = await session.get(PengumpulanTugas, pengumpulan_id)
                assert row is not None
                assert row.status == "dinilai"
                assert row.nilai == Decimal("88.50")
                assert row.dinilai_oleh == data.guru_a_user
                assert row.dinilai_at is not None

    asyncio.run(scenario())


def test_profil_siswa_tanpa_kelas_dan_normalisasi_hari() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, engine):
            data = await build_scenario(session_factory)
            user_id = await create_user(
                session_factory,
                name="Siswa Tanpa Kelas",
                email="siswa.tanpa.kelas@test",
                role="siswa",
            )

            # Model produksi menandai kelas_id NOT NULL. Untuk menguji jalur
            # defensif resolver, longgarkan constraint hanya di DB test lalu
            # kembalikan setelah baris uji dihapus.
            async with engine.begin() as conn:
                await conn.execute(
                    text("ALTER TABLE siswa ALTER COLUMN kelas_id DROP NOT NULL")
                )

            siswa_id = None

            try:
                siswa_id = await add_siswa(
                    session_factory,
                    None,
                    "N999",
                    "Siswa Tanpa Kelas",
                    user_id=user_id,
                )
                token = await issue_session_token(session_factory, user_id)

                _, body_profil = await gql_post(
                    client,
                    f"{{ profilSiswa(siswaId: {siswa_id}) {{ siswaId kelas {{ id }} jadwal {{ id }} }} }}",
                    token,
                )
                assert "errors" not in body_profil, body_profil
                assert body_profil["data"]["profilSiswa"] == {
                    "siswaId": siswa_id,
                    "kelas": None,
                    "jadwal": [],
                }
            finally:
                if siswa_id is not None:
                    async with session_factory() as session:
                        await session.execute(
                            delete(Siswa).where(Siswa.id == siswa_id)
                        )
                        await session.commit()

                async with engine.begin() as conn:
                    await conn.execute(
                        text("ALTER TABLE siswa ALTER COLUMN kelas_id SET NOT NULL")
                    )

            token_siswa = await issue_session_token(
                session_factory, data.siswa_a_user
            )
            _, body_hari = await gql_post(
                client, '{ jadwal(hari: " Senin ") { hari } }', token_siswa
            )
            assert "errors" not in body_hari, body_hari
            assert [row["hari"] for row in body_hari["data"]["jadwal"]] == ["senin"]

            _, body_hari_salah = await gql_post(
                client, '{ jadwal(hari: "libur") { hari } }', token_siswa
            )
            assert _error_code(body_hari_salah) == "BAD_USER_INPUT", body_hari_salah

    asyncio.run(scenario())
