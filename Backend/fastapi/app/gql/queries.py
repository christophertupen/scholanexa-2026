"""Operasi baca GraphQL untuk data akademik yang tersedia lewat REST.

Otorisasi dicek per resolver: siswa hanya datanya sendiri dan orang tua hanya
anak yang tertaut. Relasi dimuat lewat DataLoader agar tidak terjadi N+1.
Registrasi, OTP, login, logout, webhook Midtrans, unggah/unduh berkas tetap REST.
"""

from typing import Any

import strawberry
from sqlalchemy import case, select
from sqlalchemy.ext.asyncio import AsyncSession
from strawberry.types import Info

from ..models import (
    Guru,
    Jadwal,
    Kelas,
    MataPelajaran,
    OrangTua,
    Siswa,
    SiswaOrangTua,
    User,
)
from .context import GqlContext
from .errors import bad_user_input, forbidden
from .loaders import Loaders
from .permissions import HasRole, IsAuthenticated
from .types.guru import (
    GuruProfilType,
    GuruSayaType,
    KelasDiampuType,
)
from .types.jadwal import JadwalType
from .types.kelas import KelasType
from .types.mata_pelajaran import MataPelajaranType
from .types.orang_tua import AnakType, OrangTuaProfilType, OrangTuaType
from .types.siswa import ProfilSiswaType, SiswaProfilType, SiswaRingkasType
from .types.user import UserType

# Batas jumlah baris siswa per kelas (permintaan lebih besar dipangkas).
MAX_SISWA_PER_KELAS = 100
DEFAULT_SISWA_PER_KELAS = 50

# Urutan kronologis hari untuk ORDER BY (bukan alfabetis).
HARI_URUT = {
    "senin": 1,
    "selasa": 2,
    "rabu": 3,
    "kamis": 4,
    "jumat": 5,
    "sabtu": 6,
    "minggu": 7,
}
JADWAL_URUT_HARI = case(HARI_URUT, value=Jadwal.hari, else_=99)


async def _current_siswa(db: AsyncSession, user: User) -> Siswa | None:
    return await db.scalar(
        select(Siswa).where(Siswa.user_id == user.id).limit(1)
    )


async def _current_guru(db: AsyncSession, user: User) -> Guru | None:
    return await db.scalar(
        select(Guru).where(Guru.user_id == user.id).limit(1)
    )


async def _current_orang_tua(db: AsyncSession, user: User) -> OrangTua | None:
    return await db.scalar(
        select(OrangTua).where(OrangTua.user_id == user.id).limit(1)
    )


async def _teaches_kelas(
    db: AsyncSession, guru_id: int, kelas_id: int | None
) -> bool:
    if kelas_id is None:
        return False

    found = await db.scalar(
        select(Jadwal.id)
        .where(Jadwal.guru_id == guru_id, Jadwal.kelas_id == kelas_id)
        .limit(1)
    )
    return found is not None


async def _is_linked_child(
    db: AsyncSession, orang_tua_id: int, siswa_id: int
) -> bool:
    found = await db.scalar(
        select(SiswaOrangTua.id)
        .where(
            SiswaOrangTua.orang_tua_id == orang_tua_id,
            SiswaOrangTua.siswa_id == siswa_id,
            SiswaOrangTua.status == "active",
        )
        .limit(1)
    )
    return found is not None


async def _load_me_profile(
    db: AsyncSession, user: User, loaders: Loaders
) -> tuple[
    SiswaProfilType | None, GuruProfilType | None, OrangTuaProfilType | None
]:
    """Muat profil tambahan sesuai role pengguna untuk query `me`."""
    if user.role == "siswa":
        siswa = await _current_siswa(db, user)

        if siswa is None:
            return None, None, None

        kelas = (
            await loaders.kelas.load(siswa.kelas_id)
            if siswa.kelas_id is not None
            else None
        )

        return (
            SiswaProfilType(
                siswa_id=siswa.id,
                nis=siswa.nis,
                nama=siswa.nama,
                kelas=KelasType.from_model(kelas) if kelas is not None else None,
            ),
            None,
            None,
        )

    if user.role == "guru":
        guru = await _current_guru(db, user)

        if guru is None:
            return None, None, None

        return (
            None,
            GuruProfilType(
                guru_id=guru.id,
                nip=guru.nip,
                nama=guru.nama,
                nomor_telepon=guru.nomor_telepon,
            ),
            None,
        )

    if user.role == "orang_tua":
        orang_tua = await _current_orang_tua(db, user)

        if orang_tua is None:
            return None, None, None

        rows = (
            await db.execute(
                select(Siswa, Kelas)
                .join(SiswaOrangTua, SiswaOrangTua.siswa_id == Siswa.id)
                .outerjoin(Kelas, Kelas.id == Siswa.kelas_id)
                .where(
                    SiswaOrangTua.orang_tua_id == orang_tua.id,
                    SiswaOrangTua.status == "active",
                )
                .order_by(Siswa.id)
            )
        ).all()

        return (
            None,
            None,
            OrangTuaProfilType(
                orang_tua_id=orang_tua.id,
                nama=orang_tua.nama,
                anak=[
                    AnakType(
                        siswa_id=siswa.id,
                        nis=siswa.nis,
                        nama=siswa.nama,
                        kelas=(
                            KelasType.from_model(kelas)
                            if kelas is not None
                            else None
                        ),
                    )
                    for siswa, kelas in rows
                ],
            ),
        )

    return None, None, None


async def _jadwal_rows(
    db: AsyncSession, kelas_id: int
) -> list[JadwalType]:
    rows = (
        (
            await db.execute(
                select(Jadwal)
                .where(Jadwal.kelas_id == kelas_id)
                .order_by(JADWAL_URUT_HARI, Jadwal.jam_mulai)
            )
        )
        .scalars()
        .all()
    )
    return [JadwalType.from_model(row) for row in rows]


@strawberry.type
class Query:
    @strawberry.field
    def ping(self) -> str:
        """Health check ringan GraphQL tanpa autentikasi."""
        return "pong"

    @strawberry.field(permission_classes=[IsAuthenticated, HasRole])
    async def me(self, info: Info[GqlContext, Any]) -> UserType:
        """Identitas pengguna login beserta profil sesuai role."""
        assert info.context.auth is not None
        user = info.context.auth.user
        siswa, guru, orang_tua = await _load_me_profile(
            info.context.db, user, info.context.loaders
        )

        return UserType(
            id=user.id,
            name=user.name,
            email=user.email,
            role=user.role,
            siswa=siswa,
            guru=guru,
            orang_tua=orang_tua,
        )

    @strawberry.field(permission_classes=[IsAuthenticated, HasRole])
    async def jadwal(
        self,
        info: Info[GqlContext, Any],
        hari: str | None = None,
        siswa_id: int | None = None,
    ) -> list[JadwalType]:
        """Jadwal sesuai role: kelas siswa, jadwal guru, atau anak orang tua."""
        assert info.context.auth is not None
        user = info.context.auth.user
        db = info.context.db
        stmt = select(Jadwal)

        if user.role == "siswa":
            siswa = await _current_siswa(db, user)

            if siswa is None:
                forbidden("Profil siswa tidak ditemukan.")

            if siswa_id is not None and siswa_id != siswa.id:
                forbidden()

            stmt = stmt.where(Jadwal.kelas_id == siswa.kelas_id)
        elif user.role == "guru":
            guru = await _current_guru(db, user)

            if guru is None:
                forbidden("Profil guru tidak ditemukan.")

            # `siswaId` opsional untuk guru: bila diisi, siswa harus berada di
            # kelas yang diajar guru tersebut.
            if siswa_id is not None:
                siswa = await db.get(Siswa, siswa_id)

                if siswa is None or not await _teaches_kelas(
                    db, guru.id, siswa.kelas_id
                ):
                    forbidden()

            stmt = stmt.where(Jadwal.guru_id == guru.id)
        elif user.role == "orang_tua":
            if siswa_id is None:
                bad_user_input("siswaId wajib diisi untuk orang tua.")

            orang_tua = await _current_orang_tua(db, user)

            if orang_tua is None or not await _is_linked_child(
                db, orang_tua.id, siswa_id
            ):
                forbidden()

            siswa = await db.get(Siswa, siswa_id)

            if siswa is None:
                forbidden()

            stmt = stmt.where(Jadwal.kelas_id == siswa.kelas_id)
        else:
            forbidden()

        if hari is not None:
            hari = hari.strip().lower()

            if hari not in HARI_URUT:
                bad_user_input("Hari tidak valid.")

            stmt = stmt.where(Jadwal.hari == hari)

        stmt = stmt.order_by(JADWAL_URUT_HARI, Jadwal.jam_mulai)
        rows = (await db.execute(stmt)).scalars().all()
        return [JadwalType.from_model(row) for row in rows]

    @strawberry.field(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def kelas_diampu(
        self, info: Info[GqlContext, Any]
    ) -> list[KelasDiampuType]:
        """Kelas yang diajar guru beserta mata pelajaran di tiap kelas."""
        assert info.context.auth is not None
        guru = await _current_guru(info.context.db, info.context.auth.user)

        if guru is None:
            forbidden("Profil guru tidak ditemukan.")

        rows = (
            await info.context.db.execute(
                select(Jadwal.kelas_id, Jadwal.mata_pelajaran_id)
                .where(Jadwal.guru_id == guru.id)
                .distinct()
                .order_by(Jadwal.kelas_id, Jadwal.mata_pelajaran_id)
            )
        ).all()

        grouped: dict[int, list[int]] = {}
        for kelas_id, mata_pelajaran_id in rows:
            grouped.setdefault(kelas_id, []).append(mata_pelajaran_id)

        if not grouped:
            return []

        kelas_rows = await info.context.loaders.kelas.load_many(list(grouped))
        mapel_ids = [mid for ids in grouped.values() for mid in ids]
        mapel_rows = await info.context.loaders.mata_pelajaran.load_many(mapel_ids)
        kelas_by_id = {row.id: row for row in kelas_rows if row is not None}
        mapel_by_id = {row.id: row for row in mapel_rows if row is not None}

        result: list[KelasDiampuType] = []

        for kelas_id, mapel_ids_for_kelas in grouped.items():
            kelas = kelas_by_id.get(kelas_id)

            if kelas is None:
                continue

            result.append(
                KelasDiampuType(
                    kelas=KelasType.from_model(kelas),
                    mata_pelajaran=[
                        MataPelajaranType.from_model(mapel_by_id[mid])
                        for mid in mapel_ids_for_kelas
                        if mid in mapel_by_id
                    ],
                )
            )

        return result

    @strawberry.field(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def siswa_per_kelas(
        self,
        info: Info[GqlContext, Any],
        kelas_id: int,
        limit: int = DEFAULT_SISWA_PER_KELAS,
        offset: int = 0,
    ) -> list[SiswaRingkasType]:
        """Daftar siswa pada kelas yang diajar guru (maksimum 100 baris)."""
        assert info.context.auth is not None
        db = info.context.db
        guru = await _current_guru(db, info.context.auth.user)

        if guru is None:
            forbidden("Profil guru tidak ditemukan.")

        if not await _teaches_kelas(db, guru.id, kelas_id):
            forbidden()

        effective_limit = min(max(limit, 1), MAX_SISWA_PER_KELAS)
        effective_offset = max(offset, 0)
        rows = (
            (
                await db.execute(
                    select(Siswa)
                    .where(Siswa.kelas_id == kelas_id)
                    .order_by(Siswa.nama)
                    .offset(effective_offset)
                    .limit(effective_limit)
                )
            )
            .scalars()
            .all()
        )
        return [
            SiswaRingkasType(id=row.id, nis=row.nis, nama=row.nama)
            for row in rows
        ]

    @strawberry.field(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def guru_saya(self, info: Info[GqlContext, Any]) -> GuruSayaType:
        """Profil guru login beserta daftar mata pelajaran yang diampu."""
        assert info.context.auth is not None
        guru = await _current_guru(info.context.db, info.context.auth.user)

        if guru is None:
            forbidden("Profil guru tidak ditemukan.")

        mapel_rows = await info.context.loaders.mata_pelajaran_by_guru.load(
            guru.id
        )

        return GuruSayaType(
            guru_id=guru.id,
            nip=guru.nip,
            nama=guru.nama,
            nomor_telepon=guru.nomor_telepon,
            mata_pelajaran=[
                MataPelajaranType.from_model(row) for row in mapel_rows
            ],
        )

    @strawberry.field(permission_classes=[IsAuthenticated, HasRole])
    async def daftar_mata_pelajaran(
        self, info: Info[GqlContext, Any]
    ) -> list[MataPelajaranType]:
        """Seluruh mata pelajaran yang tersedia."""
        rows = (
            (
                await info.context.db.execute(
                    select(MataPelajaran).order_by(MataPelajaran.nama_mapel)
                )
            )
            .scalars()
            .all()
        )
        return [MataPelajaranType.from_model(row) for row in rows]

    @strawberry.field(permission_classes=[IsAuthenticated, HasRole])
    async def profil_siswa(
        self, info: Info[GqlContext, Any], siswa_id: int
    ) -> ProfilSiswaType:
        """Profil siswa untuk siswa sendiri, orang tua tertaut, atau guru pengajar."""
        assert info.context.auth is not None
        user = info.context.auth.user
        db = info.context.db
        siswa = await db.get(Siswa, siswa_id)

        if siswa is None:
            bad_user_input("Siswa tidak ditemukan.")

        is_self = user.role == "siswa" and siswa.user_id == user.id
        allowed = is_self

        if not allowed and user.role == "orang_tua":
            orang_tua = await _current_orang_tua(db, user)
            allowed = orang_tua is not None and await _is_linked_child(
                db, orang_tua.id, siswa.id
            )

        if not allowed and user.role == "guru":
            guru = await _current_guru(db, user)
            allowed = guru is not None and await _teaches_kelas(
                db, guru.id, siswa.kelas_id
            )

        if not allowed:
            forbidden()

        kelas = (
            await info.context.loaders.kelas.load(siswa.kelas_id)
            if siswa.kelas_id is not None
            else None
        )
        orang_tua_rows = await info.context.loaders.orang_tua_by_siswa.load(
            siswa.id
        )

        return ProfilSiswaType(
            siswa_id=siswa.id,
            nis=siswa.nis,
            nama=siswa.nama,
            kelas=KelasType.from_model(kelas) if kelas is not None else None,
            jadwal=(
                await _jadwal_rows(db, siswa.kelas_id)
                if siswa.kelas_id is not None
                else []
            ),
            orang_tua=[
                OrangTuaType(
                    id=row.id,
                    nama=row.nama,
                    nomor_telepon=row.nomor_telepon,
                )
                for row in orang_tua_rows
            ],
            alamat=siswa.alamat if is_self else None,
            nomor_telepon=siswa.nomor_telepon if is_self else None,
        )
