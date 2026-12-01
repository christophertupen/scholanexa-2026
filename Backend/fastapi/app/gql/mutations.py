"""Operasi tulis GraphQL untuk nilai semester, tugas, dan penilaian tugas.

Aturan bisnis mengikuti Laravel (`NilaiSemesterService`) dan endpoint REST:
guru hanya boleh menulis untuk mata pelajaran/kelas yang diajar, siswa harus
anggota kelas tersebut, dan riwayat nilai ditulis dalam transaksi yang sama.
Registrasi, OTP, login, logout, unggah/unduh berkas tetap ditangani REST.
"""

import math
from datetime import datetime
from decimal import Decimal
from typing import Any

import strawberry
from sqlalchemy import select
from strawberry.types import Info

from ..models import (
    Guru,
    Jadwal,
    Kelas,
    MataPelajaran,
    NilaiSemester,
    NilaiSemesterRiwayat,
    PengumpulanTugas,
    Siswa,
    TahunAjaran,
    Tugas,
)
from ..utils import APP_TZ, now_local
from .context import GqlContext
from .errors import bad_user_input, forbidden, not_found
from .permissions import HasRole, IsAuthenticated
from .types.nilai import NilaiSemesterType
from .types.tugas import HapusTugasType, PengumpulanTugasType, TugasType

SEMESTER_VALID = {"ganjil", "genap"}
STATUS_LULUS_VALID = {"lulus", "tidak_lulus"}


def _json_value(value: Any) -> Any:
    """Samakan representasi nilai dengan kolom JSON Laravel (decimal -> string)."""
    if isinstance(value, Decimal):
        return f"{value:.2f}"

    return value


def _stringify(value: Any) -> str:
    """Bandingkan nilai seperti cast `(string)` pada service Laravel."""
    if value is None:
        return ""

    if isinstance(value, Decimal):
        return f"{value:.2f}"

    if isinstance(value, float):
        return f"{Decimal(str(value)):.2f}"

    return str(value)


def _normalize_deadline(value: datetime) -> datetime:
    """Ubah datetime aware menjadi waktu lokal naif seperti yang disimpan DB."""
    if value.tzinfo is not None:
        return value.astimezone(APP_TZ).replace(tzinfo=None)

    return value


def _validate_deadline(value: datetime) -> datetime:
    deadline = _normalize_deadline(value)

    if deadline < now_local():
        bad_user_input("Deadline tidak boleh lebih awal dari sekarang.")

    return deadline


def _validate_nilai(value: float) -> Decimal:
    if not math.isfinite(value) or value < 0 or value > 100:
        bad_user_input("Nilai harus berada di antara 0 dan 100.")

    return Decimal(str(value)).quantize(Decimal("0.01"))


def _validate_teks(value: str, field: str, max_length: int) -> str:
    text = value.strip()

    if not text:
        bad_user_input(f"{field} wajib diisi.")

    if len(text) > max_length:
        bad_user_input(f"{field} maksimal {max_length} karakter.")

    return text


def _validate_optional_teks(value: str | None, field: str, max_length: int) -> str | None:
    if value is None:
        return None

    if len(value) > max_length:
        bad_user_input(f"{field} maksimal {max_length} karakter.")

    return value


async def _current_guru(db: Any, user: Any) -> Guru:
    guru = await db.scalar(select(Guru).where(Guru.user_id == user.id).limit(1))

    if guru is None:
        forbidden("Profil guru tidak ditemukan.")

    return guru


async def _get_siswa(db: Any, siswa_id: int) -> Siswa:
    row = await db.get(Siswa, siswa_id)

    if row is None:
        bad_user_input("Siswa tidak ditemukan.")

    return row


async def _get_mapel(db: Any, mata_pelajaran_id: int) -> MataPelajaran:
    row = await db.get(MataPelajaran, mata_pelajaran_id)

    if row is None:
        bad_user_input("Mata pelajaran tidak ditemukan.")

    return row


async def _get_kelas(db: Any, kelas_id: int) -> Kelas:
    row = await db.get(Kelas, kelas_id)

    if row is None:
        bad_user_input("Kelas tidak ditemukan.")

    return row


async def _get_tahun_ajaran(db: Any, tahun_ajaran_id: int) -> TahunAjaran:
    row = await db.get(TahunAjaran, tahun_ajaran_id)

    if row is None:
        bad_user_input("Tahun ajaran tidak ditemukan.")

    return row


async def _teaches(db: Any, guru_id: int, mata_pelajaran_id: int, kelas_id: int) -> bool:
    found = await db.scalar(
        select(Jadwal.id)
        .where(
            Jadwal.guru_id == guru_id,
            Jadwal.mata_pelajaran_id == mata_pelajaran_id,
            Jadwal.kelas_id == kelas_id,
        )
        .limit(1)
    )
    return found is not None


def _tambah_riwayat(
    db: Any,
    *,
    nilai_semester_id: int,
    diubah_oleh: int,
    aksi: str,
    perubahan: Any,
) -> None:
    """Tambahkan baris riwayat; dipisah agar mudah diuji kegagalannya."""
    db.add(
        NilaiSemesterRiwayat(
            nilai_semester_id=nilai_semester_id,
            diubah_oleh=diubah_oleh,
            aksi=aksi,
            perubahan=perubahan,
            created_at=now_local(),
        )
    )


@strawberry.type
class Mutation:
    @strawberry.mutation(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def simpan_nilai_semester(
        self,
        info: Info[GqlContext, Any],
        siswa_id: int,
        mata_pelajaran_id: int,
        tahun_ajaran_id: int,
        semester: str,
        nilai: float,
        catatan_guru: str | None = None,
        status_lulus: str | None = None,
    ) -> NilaiSemesterType:
        """Upsert nilai semester + riwayat dalam satu transaksi (khusus guru)."""
        assert info.context.auth is not None
        user = info.context.auth.user
        db = info.context.db
        guru = await _current_guru(db, user)

        semester = semester.strip().lower()
        if semester not in SEMESTER_VALID:
            bad_user_input("Semester harus ganjil atau genap.")

        if status_lulus is not None:
            status_lulus = status_lulus.strip().lower()
            if status_lulus not in STATUS_LULUS_VALID:
                bad_user_input("Status lulus harus lulus atau tidak_lulus.")

        nilai_decimal = _validate_nilai(nilai)
        siswa = await _get_siswa(db, siswa_id)
        mapel = await _get_mapel(db, mata_pelajaran_id)
        tahun_ajaran = await _get_tahun_ajaran(db, tahun_ajaran_id)

        if siswa.kelas_id is None:
            bad_user_input("Siswa belum memiliki kelas.")

        if not await _teaches(db, guru.id, mapel.id, siswa.kelas_id):
            forbidden()

        data = {
            "siswa_id": siswa.id,
            "mata_pelajaran_id": mapel.id,
            "guru_id": guru.id,
            "kelas_id": siswa.kelas_id,
            "tahun_ajaran_id": tahun_ajaran.id,
            "semester": semester,
            "nilai": nilai_decimal,
            "catatan_guru": catatan_guru,
            "status_lulus": status_lulus,
        }

        row = await db.scalar(
            select(NilaiSemester).where(
                NilaiSemester.siswa_id == siswa.id,
                NilaiSemester.mata_pelajaran_id == mapel.id,
                NilaiSemester.semester == semester,
                NilaiSemester.tahun_ajaran_id == tahun_ajaran.id,
            )
        )
        is_new = row is None

        try:
            if is_new:
                row = NilaiSemester(**data, created_at=now_local(), updated_at=now_local())
                db.add(row)
                await db.flush()
                perubahan = {
                    "data": {
                        "lama": None,
                        "baru": {key: _json_value(value) for key, value in data.items()},
                    }
                }
                aksi = "dibuat"
            else:
                before = {
                    key: _json_value(getattr(row, key)) for key in data
                }
                for key, value in data.items():
                    setattr(row, key, value)
                row.updated_at = now_local()
                await db.flush()
                after = {key: _json_value(value) for key, value in data.items()}
                perubahan = {
                    key: {"lama": before.get(key), "baru": after.get(key)}
                    for key in data
                    if _stringify(before.get(key)) != _stringify(after.get(key))
                }
                aksi = "diubah"

            _tambah_riwayat(
                db,
                nilai_semester_id=row.id,
                diubah_oleh=user.id,
                aksi=aksi,
                perubahan=perubahan,
            )
            await db.commit()
        except Exception:
            await db.rollback()
            raise

        return NilaiSemesterType.from_model(row)

    @strawberry.mutation(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def buat_tugas(
        self,
        info: Info[GqlContext, Any],
        mata_pelajaran_id: int,
        kelas_id: int,
        judul: str,
        deadline: datetime,
        deskripsi: str | None = None,
        file_path: str | None = None,
        file_name: str | None = None,
    ) -> TugasType:
        """Buat tugas baru; `guruId` diambil dari akun login."""
        assert info.context.auth is not None
        db = info.context.db
        guru = await _current_guru(db, info.context.auth.user)
        mapel = await _get_mapel(db, mata_pelajaran_id)
        kelas = await _get_kelas(db, kelas_id)

        if not await _teaches(db, guru.id, mapel.id, kelas.id):
            forbidden()

        judul_bersih = _validate_teks(judul, "Judul", 255)
        file_path = _validate_optional_teks(file_path, "File path", 500)
        file_name = _validate_optional_teks(file_name, "File name", 255)
        deadline_lokal = _validate_deadline(deadline)

        row = Tugas(
            guru_id=guru.id,
            mata_pelajaran_id=mapel.id,
            kelas_id=kelas.id,
            judul=judul_bersih,
            deskripsi=deskripsi,
            file_path=file_path,
            file_name=file_name,
            deadline=deadline_lokal,
            created_at=now_local(),
            updated_at=now_local(),
        )
        db.add(row)
        await db.commit()

        return TugasType.from_model(row)

    @strawberry.mutation(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def ubah_tugas(
        self,
        info: Info[GqlContext, Any],
        tugas_id: int,
        mata_pelajaran_id: int | None = None,
        kelas_id: int | None = None,
        judul: str | None = None,
        deskripsi: str | None = None,
        file_path: str | None = None,
        file_name: str | None = None,
        deadline: datetime | None = None,
    ) -> TugasType:
        """Ubah tugas milik guru login; deadline baru tidak boleh sudah lewat."""
        assert info.context.auth is not None
        db = info.context.db
        guru = await _current_guru(db, info.context.auth.user)
        row = await db.get(Tugas, tugas_id)

        if row is None:
            not_found("Tugas")

        if row.guru_id != guru.id:
            forbidden()

        target_mapel_id = (
            mata_pelajaran_id if mata_pelajaran_id is not None else row.mata_pelajaran_id
        )
        target_kelas_id = kelas_id if kelas_id is not None else row.kelas_id
        mapel = await _get_mapel(db, target_mapel_id)
        kelas = await _get_kelas(db, target_kelas_id)

        if not await _teaches(db, guru.id, mapel.id, kelas.id):
            forbidden()

        if judul is not None:
            row.judul = _validate_teks(judul, "Judul", 255)

        if deskripsi is not None:
            row.deskripsi = deskripsi

        if file_path is not None:
            row.file_path = _validate_optional_teks(file_path, "File path", 500)

        if file_name is not None:
            row.file_name = _validate_optional_teks(file_name, "File name", 255)

        if deadline is not None:
            row.deadline = _validate_deadline(deadline)

        row.mata_pelajaran_id = mapel.id
        row.kelas_id = kelas.id
        row.updated_at = now_local()
        await db.commit()

        return TugasType.from_model(row)

    @strawberry.mutation(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def hapus_tugas(
        self, info: Info[GqlContext, Any], tugas_id: int
    ) -> HapusTugasType:
        """Hapus tugas milik guru login beserta pengumpulannya."""
        assert info.context.auth is not None
        db = info.context.db
        guru = await _current_guru(db, info.context.auth.user)
        row = await db.get(Tugas, tugas_id)

        if row is None:
            not_found("Tugas")

        if row.guru_id != guru.id:
            forbidden()

        await db.delete(row)
        await db.commit()

        return HapusTugasType(id=tugas_id, dihapus=True)

    @strawberry.mutation(
        permission_classes=[IsAuthenticated, HasRole.for_roles("guru")]
    )
    async def beri_nilai_tugas(
        self,
        info: Info[GqlContext, Any],
        pengumpulan_id: int,
        nilai: float,
        catatan_guru: str | None = None,
    ) -> PengumpulanTugasType:
        """Beri nilai pengumpulan tugas milik guru login."""
        assert info.context.auth is not None
        db = info.context.db
        guru = await _current_guru(db, info.context.auth.user)
        row = await db.get(PengumpulanTugas, pengumpulan_id)

        if row is None:
            not_found("Pengumpulan tugas")

        tugas = await db.get(Tugas, row.tugas_id)

        if tugas is None:
            not_found("Tugas")

        if tugas.guru_id != guru.id:
            forbidden()

        nilai_decimal = _validate_nilai(nilai)
        row.nilai = nilai_decimal
        row.catatan_guru = catatan_guru
        row.status = "dinilai"
        row.dinilai_oleh = info.context.auth.user.id
        row.dinilai_at = now_local()
        row.updated_at = now_local()
        await db.commit()

        return PengumpulanTugasType.from_model(row)
