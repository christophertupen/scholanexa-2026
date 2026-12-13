"""Test query GraphQL lanjutan: jadwal, profil, kelas diampu, dan anti N+1.

Seluruh tes memakai database `scholanexa_test` terpisah dan tidak mengubah
tes GraphQL dasar yang sudah ada.
"""

import asyncio
from contextlib import asynccontextmanager
from datetime import date, time
from types import SimpleNamespace

from httpx import ASGITransport, AsyncClient
from sqlalchemy import event, text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.database import get_db
from app.main import app
from app.models import (
    Base,
    Guru,
    GuruMataPelajaran,
    Jadwal,
    Kelas,
    MataPelajaran,
    OrangTua,
    Siswa,
    SiswaOrangTua,
    TahunAjaran,
)
from app.utils import now_local
from tests.conftest import TEST_DATABASE_URL
from tests.test_graphql import create_user, gql_post, issue_session_token

# Batas atas jumlah kueri SQL untuk 20+ jadwal beserta relasinya.
MAX_QUERIES_N_PLUS_ONE = 15


@asynccontextmanager
async def gql_ctx():
    """Siapkan database test kosong, client HTTP, dan engine untuk hitung kueri."""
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
            yield client, session_factory, engine
    finally:
        app.dependency_overrides.clear()
        await engine.dispose()


class QueryCounter:
    """Hitung jumlah statement SQL yang dieksekusi selama satu blok."""

    def __init__(self, engine) -> None:
        self.engine = engine
        self.count = 0
        self.statements: list[str] = []

    def _on_execute(self, conn, cursor, statement, parameters, context, many) -> None:
        self.count += 1
        self.statements.append(statement)

    def start(self) -> None:
        event.listen(self.engine.sync_engine, "before_cursor_execute", self._on_execute)

    def stop(self) -> None:
        event.remove(self.engine.sync_engine, "before_cursor_execute", self._on_execute)


def _error_code(body: dict) -> str | None:
    errors = body.get("errors")

    if not errors:
        return None

    return errors[0].get("extensions", {}).get("code")


# ---------------------------------------------------------------------------
# Helper penyiapan data
# ---------------------------------------------------------------------------


async def add_tahun_ajaran(session_factory) -> int:
    async with session_factory() as session:
        now = now_local()
        row = TahunAjaran(
            tahun_ajaran="2026/2027",
            tanggal_mulai=date(2026, 7, 1),
            tanggal_selesai=date(2027, 6, 30),
            is_active=True,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_kelas(session_factory, tahun_ajaran_id: int, nama: str, tingkat: int) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Kelas(
            tahun_ajaran_id=tahun_ajaran_id,
            tingkat=tingkat,
            nama_kelas=nama,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_mapel(session_factory, kode: str, nama: str) -> int:
    async with session_factory() as session:
        now = now_local()
        row = MataPelajaran(
            kode_mapel=kode,
            nama_mapel=nama,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_guru(
    session_factory, user_id: int, nip: str, nama: str, telepon: str
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Guru(
            user_id=user_id,
            nip=nip,
            nama=nama,
            nomor_telepon=telepon,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_siswa(
    session_factory,
    kelas_id: int,
    nis: str,
    nama: str,
    *,
    user_id: int | None = None,
    alamat: str | None = None,
    telepon: str | None = None,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Siswa(
            user_id=user_id,
            kelas_id=kelas_id,
            nis=nis,
            nama=nama,
            alamat=alamat,
            nomor_telepon=telepon,
            status="aktif",
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_orang_tua(
    session_factory, user_id: int, nama: str, telepon: str
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = OrangTua(
            user_id=user_id,
            nama=nama,
            nomor_telepon=telepon,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def link_orang_tua(
    session_factory, siswa_id: int, orang_tua_id: int, status: str = "active"
) -> None:
    async with session_factory() as session:
        now = now_local()
        session.add(
            SiswaOrangTua(
                siswa_id=siswa_id,
                orang_tua_id=orang_tua_id,
                status=status,
                verified_at=now if status == "active" else None,
                linked_via="nis",
                created_at=now,
                updated_at=now,
            )
        )
        await session.commit()


async def add_jadwal(
    session_factory,
    kelas_id: int,
    guru_id: int,
    mata_pelajaran_id: int,
    hari: str,
    mulai: time,
    selesai: time,
    ruang: str,
) -> int:
    async with session_factory() as session:
        now = now_local()
        row = Jadwal(
            kelas_id=kelas_id,
            guru_id=guru_id,
            mata_pelajaran_id=mata_pelajaran_id,
            hari=hari,
            jam_mulai=mulai,
            jam_selesai=selesai,
            ruang=ruang,
            created_at=now,
            updated_at=now,
        )
        session.add(row)
        await session.commit()
        await session.refresh(row)
        return row.id


async def add_guru_mapel(session_factory, guru_id: int, mata_pelajaran_id: int) -> None:
    async with session_factory() as session:
        now = now_local()
        session.add(
            GuruMataPelajaran(
                guru_id=guru_id,
                mata_pelajaran_id=mata_pelajaran_id,
                created_at=now,
                updated_at=now,
            )
        )
        await session.commit()


async def build_scenario(session_factory) -> SimpleNamespace:
    """Bangun data: guru A mengajar 10-A, guru B mengajar 11-A, dua ortu aktif."""
    ta = await add_tahun_ajaran(session_factory)
    kelas_a = await add_kelas(session_factory, ta, "10-A", 10)
    kelas_b = await add_kelas(session_factory, ta, "11-A", 11)
    mapel_1 = await add_mapel(session_factory, "MAT-01", "Matematika")
    mapel_2 = await add_mapel(session_factory, "BIN-01", "Bahasa Indonesia")

    guru_a_user = await create_user(
        session_factory, name="Guru A", email="guru.a@test", role="guru"
    )
    guru_b_user = await create_user(
        session_factory, name="Guru B", email="guru.b@test", role="guru"
    )
    guru_a = await add_guru(session_factory, guru_a_user, "G001", "Guru A", "0811")
    guru_b = await add_guru(session_factory, guru_b_user, "G002", "Guru B", "0812")

    siswa_a_user = await create_user(
        session_factory, name="Siswa A", email="siswa.a@test", role="siswa"
    )
    siswa_b_user = await create_user(
        session_factory, name="Siswa B", email="siswa.b@test", role="siswa"
    )
    siswa_a = await add_siswa(
        session_factory,
        kelas_a,
        "N001",
        "Siswa A",
        user_id=siswa_a_user,
        alamat="Jl. A",
        telepon="0821",
    )
    siswa_b = await add_siswa(
        session_factory,
        kelas_b,
        "N002",
        "Siswa B",
        user_id=siswa_b_user,
        alamat="Jl. B",
        telepon="0822",
    )

    ortu_a_user = await create_user(
        session_factory, name="Ortu A", email="ortu.a@test", role="orang_tua"
    )
    ortu_b_user = await create_user(
        session_factory, name="Ortu B", email="ortu.b@test", role="orang_tua"
    )
    ortu_a = await add_orang_tua(session_factory, ortu_a_user, "Ortu A", "0831")
    ortu_b = await add_orang_tua(session_factory, ortu_b_user, "Ortu B", "0832")

    await link_orang_tua(session_factory, siswa_a, ortu_a, "active")
    await link_orang_tua(session_factory, siswa_b, ortu_b, "active")

    jadwal_a = await add_jadwal(
        session_factory, kelas_a, guru_a, mapel_1, "senin", time(7, 0), time(8, 30), "R-1"
    )
    jadwal_a2 = await add_jadwal(
        session_factory, kelas_a, guru_a, mapel_2, "selasa", time(7, 0), time(8, 30), "R-1"
    )
    jadwal_b = await add_jadwal(
        session_factory, kelas_b, guru_b, mapel_1, "senin", time(7, 0), time(8, 30), "R-2"
    )
    await add_guru_mapel(session_factory, guru_a, mapel_1)

    return SimpleNamespace(
        ta=ta,
        kelas_a=kelas_a,
        kelas_b=kelas_b,
        mapel_1=mapel_1,
        mapel_2=mapel_2,
        guru_a_user=guru_a_user,
        guru_b_user=guru_b_user,
        guru_a=guru_a,
        guru_b=guru_b,
        siswa_a_user=siswa_a_user,
        siswa_b_user=siswa_b_user,
        siswa_a=siswa_a,
        siswa_b=siswa_b,
        ortu_a_user=ortu_a_user,
        ortu_b_user=ortu_b_user,
        ortu_a=ortu_a,
        ortu_b=ortu_b,
        jadwal_a=jadwal_a,
        jadwal_a2=jadwal_a2,
        jadwal_b=jadwal_b,
    )


# ---------------------------------------------------------------------------
# Tes
# ---------------------------------------------------------------------------


def test_jadwal_siswa_hanya_kelasnya_dan_tolak_siswa_lain() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.siswa_a_user)

            status, body = await gql_post(
                client, "{ jadwal { kelas { id } } }", token
            )
            assert status == 200
            assert "errors" not in body, body
            assert body["data"]["jadwal"]
            assert {row["kelas"]["id"] for row in body["data"]["jadwal"]} == {
                data.kelas_a
            }

            _, body_other = await gql_post(
                client, f"{{ jadwal(siswaId: {data.siswa_b}) {{ id }} }}", token
            )
            assert _error_code(body_other) == "FORBIDDEN"

            _, body_self = await gql_post(
                client, f"{{ jadwal(siswaId: {data.siswa_a}) {{ id }} }}", token
            )
            assert "errors" not in body_self, body_self

    asyncio.run(scenario())


def test_jadwal_orang_tua_hanya_anak_tertaut() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.ortu_a_user)

            _, body_ok = await gql_post(
                client,
                f"{{ jadwal(siswaId: {data.siswa_a}) {{ kelas {{ id }} }} }}",
                token,
            )
            assert "errors" not in body_ok, body_ok
            assert {row["kelas"]["id"] for row in body_ok["data"]["jadwal"]} == {
                data.kelas_a
            }

            _, body_other = await gql_post(
                client,
                f"{{ jadwal(siswaId: {data.siswa_b}) {{ id }} }}",
                token,
            )
            assert _error_code(body_other) == "FORBIDDEN"

            _, body_missing = await gql_post(client, "{ jadwal { id } }", token)
            assert _error_code(body_missing) == "BAD_USER_INPUT"

    asyncio.run(scenario())


def test_guru_hanya_kelas_yang_diajar() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.guru_a_user)

            _, body_ok = await gql_post(
                client,
                f"{{ siswaPerKelas(kelasId: {data.kelas_a}) {{ id nis nama }} }}",
                token,
            )
            assert "errors" not in body_ok, body_ok
            assert [row["id"] for row in body_ok["data"]["siswaPerKelas"]] == [
                data.siswa_a
            ]

            _, body_other = await gql_post(
                client,
                f"{{ siswaPerKelas(kelasId: {data.kelas_b}) {{ id }} }}",
                token,
            )
            assert _error_code(body_other) == "FORBIDDEN"

            _, body_kelas = await gql_post(
                client,
                "{ kelasDiampu { kelas { id } mataPelajaran { kodeMapel } } }",
                token,
            )
            assert "errors" not in body_kelas, body_kelas
            assert [row["kelas"]["id"] for row in body_kelas["data"]["kelasDiampu"]] == [
                data.kelas_a
            ]

            # `siswaId` opsional untuk guru, tetapi bila diisi harus siswa pada
            # kelas yang diajar.
            _, body_siswa_ok = await gql_post(
                client,
                f"{{ jadwal(siswaId: {data.siswa_a}) {{ id }} }}",
                token,
            )
            assert "errors" not in body_siswa_ok, body_siswa_ok

            _, body_siswa_other = await gql_post(
                client,
                f"{{ jadwal(siswaId: {data.siswa_b}) {{ id }} }}",
                token,
            )
            assert _error_code(body_siswa_other) == "FORBIDDEN"

    asyncio.run(scenario())


def test_jadwal_urut_kronologis_hari() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.siswa_a_user)

            _, body = await gql_post(client, "{ jadwal { hari } }", token)
            assert "errors" not in body, body
            # Data kelas A: senin lalu selasa. Urutan alfabetis akan
            # menghasilkan selasa sebelum senin, jadi tes ini menjaga urutan
            # kronologis.
            assert [row["hari"] for row in body["data"]["jadwal"]] == [
                "senin",
                "selasa",
            ]

    asyncio.run(scenario())


def test_me_siswa_kelas_berbentuk_objek() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.siswa_a_user)

            _, body = await gql_post(
                client,
                "{ me { siswa { siswaId kelas { id namaKelas tingkat } } } }",
                token,
            )
            assert "errors" not in body, body
            assert body["data"]["me"]["siswa"]["kelas"] == {
                "id": data.kelas_a,
                "namaKelas": "10-A",
                "tingkat": 10,
            }

    asyncio.run(scenario())


def test_siswa_memanggil_query_khusus_guru_forbidden() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            token = await issue_session_token(session_factory, data.siswa_a_user)

            queries = [
                "{ kelasDiampu { kelas { id } } }",
                f"{{ siswaPerKelas(kelasId: {data.kelas_a}) {{ id }} }}",
                "{ guruSaya { guruId } }",
            ]

            for query in queries:
                _, body = await gql_post(client, query, token)
                assert _error_code(body) == "FORBIDDEN", (query, body)

    asyncio.run(scenario())


def test_field_sensitif_hanya_untuk_siswa_sendiri() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)
            query = (
                f"{{ profilSiswa(siswaId: {data.siswa_a}) "
                "{ alamat nomorTelepon } }"
            )

            token_self = await issue_session_token(
                session_factory, data.siswa_a_user
            )
            _, body_self = await gql_post(client, query, token_self)
            assert "errors" not in body_self, body_self
            assert body_self["data"]["profilSiswa"] == {
                "alamat": "Jl. A",
                "nomorTelepon": "0821",
            }

            # Guru yang mengajar di kelas tersebut boleh melihat profil, tetapi
            # alamat dan nomor telepon siswa disamarkan.
            token_guru = await issue_session_token(
                session_factory, data.guru_a_user
            )
            _, body_guru = await gql_post(client, query, token_guru)
            assert "errors" not in body_guru, body_guru
            assert body_guru["data"]["profilSiswa"] == {
                "alamat": None,
                "nomorTelepon": None,
            }

            # Siswa lain tidak boleh membuka profil.
            token_other = await issue_session_token(
                session_factory, data.siswa_b_user
            )
            _, body_other = await gql_post(client, query, token_other)
            assert _error_code(body_other) == "FORBIDDEN"

            # Tipe daftar siswa per kelas tidak mengekspos field sensitif.
            _, body_field = await gql_post(
                client,
                f"{{ siswaPerKelas(kelasId: {data.kelas_a}) {{ alamat }} }}",
                token_guru,
            )
            assert body_field.get("errors"), body_field

    asyncio.run(scenario())


def test_n_plus_one_jadwal_banyak_tetap_sedikit_kueri() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, engine):
            data = await build_scenario(session_factory)

            # Tambah jadwal agar total >= 20 untuk guru A.
            for index in range(22):
                await add_jadwal(
                    session_factory,
                    data.kelas_a,
                    data.guru_a,
                    data.mapel_1,
                    "rabu",
                    time(9, index % 60),
                    time(10, index % 60),
                    f"R-{index}",
                )

            token = await issue_session_token(session_factory, data.guru_a_user)

            query = (
                "{ jadwal { id hari jamMulai jamSelesai ruang "
                "kelas { id namaKelas } guru { id nip nama } "
                "mataPelajaran { id kodeMapel namaMapel } } }"
            )

            counter = QueryCounter(engine)
            counter.start()

            try:
                status, body = await gql_post(client, query, token)
            finally:
                counter.stop()

            assert status == 200
            assert "errors" not in body, body
            rows = body["data"]["jadwal"]
            assert len(rows) >= 20
            assert counter.count <= MAX_QUERIES_N_PLUS_ONE, (
                f"{len(rows)} jadwal memicu {counter.count} kueri SQL "
                f"(batas {MAX_QUERIES_N_PLUS_ONE})"
            )

            print(
                f"\n[ukur N+1] {len(rows)} jadwal -> {counter.count} kueri SQL "
                f"(batas {MAX_QUERIES_N_PLUS_ONE})"
            )

    asyncio.run(scenario())


def test_limit_siswa_per_kelas_dibatasi_seratus() -> None:
    async def scenario() -> None:
        async with gql_ctx() as (client, session_factory, _):
            data = await build_scenario(session_factory)

            async with session_factory() as session:
                now = now_local()
                session.add_all(
                    [
                        Siswa(
                            kelas_id=data.kelas_a,
                            nis=f"BULK{index:04d}",
                            nama=f"Siswa Bulk {index:04d}",
                            status="aktif",
                            created_at=now,
                            updated_at=now,
                        )
                        for index in range(120)
                    ]
                )
                await session.commit()

            token = await issue_session_token(session_factory, data.guru_a_user)

            _, body_big = await gql_post(
                client,
                f"{{ siswaPerKelas(kelasId: {data.kelas_a}, limit: 1000) "
                "{ id } }",
                token,
            )
            assert "errors" not in body_big, body_big
            assert len(body_big["data"]["siswaPerKelas"]) == 100

            _, body_default = await gql_post(
                client,
                f"{{ siswaPerKelas(kelasId: {data.kelas_a}) {{ id }} }}",
                token,
            )
            assert "errors" not in body_default, body_default
            assert len(body_default["data"]["siswaPerKelas"]) == 50

    asyncio.run(scenario())
