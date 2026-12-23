from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from typing import Annotated, Any
from uuid import uuid4

from fastapi import APIRouter, Depends, File, Request, Response, UploadFile
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from .activity import log_activity
from .config import settings
from .database import get_db
from .errors import ApiError, forbidden, not_found, validation_error
from .midtrans import buat_transaksi_snap, verifikasi_signature
from .models import (
    Absensi,
    BankSoal,
    BiayaSekolah,
    Guru,
    Jadwal,
    Kelas,
    Materi,
    MataPelajaran,
    NilaiSemester,
    NilaiSemesterRiwayat,
    OrangTua,
    PengaturanWebsite,
    PengumpulanTugas,
    Siswa,
    SiswaOrangTua,
    Tagihan,
    TahunAjaran,
    TransaksiPembayaran,
    Tugas,
    User,
)
from .pagination import paginate
from .ratelimit import limiter
from .schemas import (
    AbsensiBulkIn,
    AbsensiIn,
    BankSoalIn,
    CheckoutPembayaranIn,
    LoginIn,
    MateriIn,
    NilaiSemesterIn,
    NilaiTugasIn,
    PembayaranIn,
    PengaturanWebsiteIn,
    PengumpulanTugasIn,
    TagihanStoreIn,
    TagihanUpdateIn,
    TugasIn,
)
from .security import (
    DUMMY_PASSWORD_HASH,
    CurrentAuth,
    CurrentUser,
    build_login_response,
    require_roles,
    verify_password,
)
from .serializers import (
    serialize_absensi,
    serialize_bank_soal,
    serialize_materi,
    serialize_nilai,
    serialize_pengaturan,
    serialize_pengumpulan,
    serialize_tagihan,
    serialize_tahun_ajaran,
    serialize_transaksi,
    serialize_tugas,
    serialize_user,
)
from .uploads import simpan_upload
from .utils import now_local, to_local_naive

DbSession = Annotated[AsyncSession, Depends(get_db)]

# Role dicek per endpoint agar siswa/orang tua hanya membuka data miliknya.
ACADEMIC_READ_ROLES = ("admin", "akademik", "guru", "siswa")
ACADEMIC_WRITE_ROLES = ("admin", "akademik", "guru")
FINANCE_READ_ROLES = ("admin", "akademik", "orang_tua")

# Siswa hanya boleh membaca tagihannya sendiri; disaring di endpoint.
TAGIHAN_READ_ROLES = (*FINANCE_READ_ROLES, "siswa")
FINANCE_WRITE_ROLES = ("admin", "akademik")

auth_router = APIRouter(prefix="/auth", tags=["auth"])
academic_router = APIRouter()
finance_router = APIRouter()

MATERI_OPTIONS = (
    selectinload(Materi.guru),
    selectinload(Materi.mata_pelajaran),
    selectinload(Materi.kelas),
)
TUGAS_OPTIONS = (
    selectinload(Tugas.guru),
    selectinload(Tugas.mata_pelajaran),
    selectinload(Tugas.kelas),
)
TUGAS_SHOW_OPTIONS = (
    *TUGAS_OPTIONS,
    selectinload(Tugas.pengumpulan_tugas).selectinload(PengumpulanTugas.siswa),
)
PENGUMPULAN_OPTIONS = (
    selectinload(PengumpulanTugas.tugas),
    selectinload(PengumpulanTugas.siswa),
    selectinload(PengumpulanTugas.dinilai_oleh_user),
)
NILAI_OPTIONS = (
    selectinload(NilaiSemester.siswa),
    selectinload(NilaiSemester.mata_pelajaran),
    selectinload(NilaiSemester.guru),
    selectinload(NilaiSemester.kelas),
    selectinload(NilaiSemester.tahun_ajaran),
)
NILAI_SHOW_OPTIONS = (*NILAI_OPTIONS, selectinload(NilaiSemester.riwayat))
ABSENSI_OPTIONS = (
    selectinload(Absensi.jadwal).selectinload(Jadwal.kelas),
    selectinload(Absensi.jadwal).selectinload(Jadwal.mata_pelajaran),
    selectinload(Absensi.siswa),
    selectinload(Absensi.guru),
)
ABSENSI_SHOW_OPTIONS = (
    selectinload(Absensi.jadwal).selectinload(Jadwal.kelas),
    selectinload(Absensi.siswa),
    selectinload(Absensi.guru),
)
BANK_SOAL_OPTIONS = (
    selectinload(BankSoal.guru),
    selectinload(BankSoal.mata_pelajaran),
)
TAGIHAN_INDEX_OPTIONS = (
    selectinload(Tagihan.siswa).selectinload(Siswa.kelas),
    selectinload(Tagihan.transaksi_pembayaran),
)
TAGIHAN_SHOW_OPTIONS = (
    selectinload(Tagihan.siswa).selectinload(Siswa.kelas),
    selectinload(Tagihan.transaksi_pembayaran).selectinload(
        TransaksiPembayaran.orang_tua
    ),
    selectinload(Tagihan.dioverride_oleh_user),
)
TRANSAKSI_OPTIONS = (
    selectinload(TransaksiPembayaran.tagihan)
    .selectinload(Tagihan.siswa)
    .selectinload(Siswa.kelas),
    selectinload(TransaksiPembayaran.orang_tua),
)


async def _assert_exists(
    db: AsyncSession, model: Any, value: int | None, field: str
) -> None:
    if value is None:
        return

    found = await db.scalar(select(model.id).where(model.id == value))

    if found is None:
        raise validation_error(
            field, f"The selected {field.replace('_', ' ')} is invalid."
        )


async def _fetch(
    db: AsyncSession, model: Any, record_id: int, options: tuple, label: str
) -> Any:
    row = await db.scalar(
        select(model)
        .options(*options)
        .where(model.id == record_id)
        .execution_options(populate_existing=True)
    )

    if row is None:
        raise not_found(label)

    return row


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise ApiError(
            422,
            "The given data was invalid.",
            {"data": ["Data tidak dapat disimpan atau dihapus karena melanggar aturan database."]},
        ) from exc


def _str(value: Any) -> str:
    if value is None:
        return ""

    if isinstance(value, Decimal):
        return f"{value:.2f}"

    return str(value)


def _json_value(value: Any) -> Any:
    if isinstance(value, Decimal):
        return f"{value:.2f}"

    return value


def _now_epoch() -> int:
    return int(datetime.now(timezone.utc).timestamp())


async def _siswa_milik_user(db: AsyncSession, user: User) -> Siswa:
    row = await db.scalar(
        select(Siswa).where(Siswa.user_id == user.id).limit(1)
    )

    if row is None:
        raise forbidden()

    return row


async def _guru_milik_user(db: AsyncSession, user: User) -> Guru:
    row = await db.scalar(
        select(Guru).where(Guru.user_id == user.id).limit(1)
    )

    if row is None:
        raise forbidden()

    return row


async def _orang_tua_milik_user(db: AsyncSession, user: User) -> OrangTua:
    row = await db.scalar(
        select(OrangTua).where(OrangTua.user_id == user.id).limit(1)
    )

    if row is None:
        raise forbidden()

    return row


async def _anak_tertaut(db: AsyncSession, orang_tua_id: int) -> list[int]:
    rows = (
        (
            await db.execute(
                select(SiswaOrangTua.siswa_id).where(
                    SiswaOrangTua.orang_tua_id == orang_tua_id,
                    SiswaOrangTua.status == "active",
                )
            )
        )
        .scalars()
        .all()
    )
    return list(rows)


def _kosongkan(stmt: Any, model: Any) -> Any:
    """Filter mustahil agar query mengembalikan daftar kosong tanpa error."""
    return stmt.where(model.id < 0)


_NAMA_BULAN = (
    "Januari",
    "Februari",
    "Maret",
    "April",
    "Mei",
    "Juni",
    "Juli",
    "Agustus",
    "September",
    "Oktober",
    "November",
    "Desember",
)


def _label_periode(periode: str | None) -> str | None:
    """Ubah `2026-11` menjadi `November 2026`."""
    if not periode:
        return None

    try:
        tahun, bulan = periode.split("-", 1)
        return f"{_NAMA_BULAN[int(bulan) - 1]} {tahun}"
    except (ValueError, IndexError):
        return periode


def _label_tagihan(row: Tagihan) -> str:
    """Nama tagihan yang enak dibaca, dipakai juga sebagai item Midtrans."""
    jenis = {
        "spp": "SPP",
        "buku": "Buku Paket",
        "seragam": "Seragam",
    }.get(row.jenis, row.jenis.replace("_", " ").title())
    periode = _label_periode(row.periode)

    return f"{jenis} {periode}".strip() if periode else jenis



# ---------------------------------------------------------------------------
# Autentikasi
# ---------------------------------------------------------------------------


@auth_router.post("/login")
async def login(payload: LoginIn, db: DbSession, request: Request) -> dict:
    limiter.check(request, "login", 10)

    user = await db.scalar(select(User).where(User.email == payload.email))

    if user is None:
        # Verifikasi hash dummy agar waktu respons seragam dengan email terdaftar.
        verify_password(payload.password, DUMMY_PASSWORD_HASH)
        await log_activity(
            db,
            aksi="login_gagal",
            deskripsi=f"Login gagal untuk email tidak terdaftar: {payload.email}",
            request=request,
            properties={"email": payload.email, "alasan": "email_tidak_ditemukan"},
        )
        raise ApiError(401, "Maaf, akun Anda tidak terdaftar.")

    if not verify_password(payload.password, user.password):
        await log_activity(
            db,
            aksi="login_gagal",
            deskripsi=f"Login gagal (password salah): {payload.email}",
            user_id=user.id,
            role=user.role,
            request=request,
            properties={"email": payload.email, "alasan": "password_salah"},
        )
        raise ApiError(401, "Email atau password salah.")

    if user.role in ("admin", "akademik"):
        await log_activity(
            db,
            aksi="login_gagal",
            deskripsi=f"Login ditolak (role {user.role} hanya panel web): {user.email}",
            user_id=user.id,
            role=user.role,
            request=request,
            properties={"email": user.email, "alasan": "role_web"},
        )
        raise ApiError(
            403,
            "Akun admin dan akademik hanya dapat menggunakan panel web.",
        )

    if not user.is_active:
        await log_activity(
            db,
            aksi="login_gagal",
            deskripsi=f"Login ditolak (akun nonaktif): {user.email}",
            user_id=user.id,
            role=user.role,
            request=request,
            properties={"email": user.email, "alasan": "akun_nonaktif"},
        )
        raise ApiError(403, "Akun Anda dinonaktifkan. Hubungi pihak sekolah.")

    if user.role in ("siswa", "orang_tua") and user.email_verified_at is None:
        await log_activity(
            db,
            aksi="login_gagal",
            deskripsi=f"Login ditolak (belum verifikasi OTP): {user.email}",
            user_id=user.id,
            role=user.role,
            request=request,
            properties={"email": user.email, "alasan": "belum_verifikasi"},
        )
        raise ApiError(
            403,
            "Akun belum terverifikasi. Silakan verifikasi kode OTP terlebih dahulu.",
        )

    user.last_login_at = now_local()
    user.updated_at = now_local()
    await _commit(db)

    response = await build_login_response(db, user, request)

    await log_activity(
        db,
        aksi="login",
        deskripsi=f"Login berhasil: {user.email}",
        user_id=user.id,
        role=user.role,
        request=request,
        properties={"email": user.email, "role": user.role},
    )

    return response


async def _load_user_profil(db: AsyncSession, user: User) -> dict | None:
    """Muat ringkasan profil sesuai role user untuk GET /api/auth/me."""
    if user.role == "siswa":
        row = (
            await db.execute(
                select(
                    Siswa.id,
                    Siswa.nis,
                    Siswa.nama,
                    Siswa.kelas_id,
                    Kelas.nama_kelas,
                    Kelas.tingkat,
                )
                .select_from(Siswa)
                .outerjoin(Kelas, Kelas.id == Siswa.kelas_id)
                .where(Siswa.user_id == user.id)
                .limit(1)
            )
        ).first()

        if row is None:
            return None

        return {
            "siswa_id": row.id,
            "nis": row.nis,
            "nama": row.nama,
            "kelas_id": row.kelas_id,
            "kelas": row.nama_kelas,
            "tingkat": row.tingkat,
        }

    if user.role == "guru":
        row = (
            await db.execute(
                select(Guru.id, Guru.nip, Guru.nama, Guru.nomor_telepon)
                .where(Guru.user_id == user.id)
                .limit(1)
            )
        ).first()

        if row is None:
            return None

        return {
            "guru_id": row.id,
            "nip": row.nip,
            "nama": row.nama,
            "nomor_telepon": row.nomor_telepon,
        }

    if user.role == "orang_tua":
        rows = (
            await db.execute(
                select(
                    OrangTua.id.label("orang_tua_id"),
                    OrangTua.nama.label("orang_tua_nama"),
                    Siswa.id.label("siswa_id"),
                    Siswa.nis.label("nis"),
                    Siswa.nama.label("siswa_nama"),
                    Kelas.nama_kelas.label("kelas"),
                )
                .select_from(OrangTua)
                .outerjoin(
                    SiswaOrangTua,
                    (SiswaOrangTua.orang_tua_id == OrangTua.id)
                    & (SiswaOrangTua.status == "active"),
                )
                .outerjoin(Siswa, Siswa.id == SiswaOrangTua.siswa_id)
                .outerjoin(Kelas, Kelas.id == Siswa.kelas_id)
                .where(OrangTua.user_id == user.id)
                .order_by(OrangTua.id, Siswa.id)
            )
        ).all()

        if not rows:
            return None

        parent_id = rows[0].orang_tua_id

        return {
            "orang_tua_id": parent_id,
            "nama": rows[0].orang_tua_nama,
            "anak": [
                {
                    "siswa_id": row.siswa_id,
                    "nis": row.nis,
                    "nama": row.siswa_nama,
                    "kelas": row.kelas,
                }
                for row in rows
                if row.orang_tua_id == parent_id and row.siswa_id is not None
            ],
        }

    return None


@auth_router.get("/me")
async def me(user: CurrentUser, db: DbSession) -> dict:
    data = serialize_user(user)
    assert data is not None
    data["profil"] = await _load_user_profil(db, user)

    return data


@auth_router.post("/logout")
async def logout(auth: CurrentAuth, db: DbSession, request: Request) -> dict:
    auth.session.revoked_at = now_local()
    await db.commit()

    await log_activity(
        db,
        aksi="logout",
        deskripsi=f"Logout: {auth.user.email}",
        user_id=auth.user.id,
        role=auth.user.role,
        request=request,
        properties={"email": auth.user.email},
    )

    return {"message": "Logout berhasil."}


# ---------------------------------------------------------------------------
# Tahun ajaran
# ---------------------------------------------------------------------------


@academic_router.get(
    "/tahun-ajaran",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def tahun_ajaran_index(db: DbSession) -> list[dict]:
    rows = (
        (
            await db.execute(
                select(TahunAjaran).order_by(TahunAjaran.tanggal_mulai.desc())
            )
        )
        .scalars()
        .all()
    )

    return [serialize_tahun_ajaran(row) for row in rows]


# ---------------------------------------------------------------------------
# Materi
# ---------------------------------------------------------------------------


@academic_router.get(
    "/materi", dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))]
)
async def materi_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    kelas_id: int | None = None,
    mata_pelajaran_id: int | None = None,
) -> dict:
    stmt = select(Materi).options(*MATERI_OPTIONS).order_by(Materi.created_at.desc())

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa.kelas_id is None:
            return await paginate(
                db, _kosongkan(stmt, Materi), request, 20, serialize_materi
            )

        stmt = stmt.where(Materi.kelas_id == siswa.kelas_id)
    elif kelas_id is not None:
        stmt = stmt.where(Materi.kelas_id == kelas_id)

    if mata_pelajaran_id is not None:
        stmt = stmt.where(Materi.mata_pelajaran_id == mata_pelajaran_id)

    return await paginate(db, stmt, request, 20, serialize_materi)


@academic_router.post(
    "/materi",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def materi_store(payload: MateriIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")

    row = Materi(**data, created_at=now_local(), updated_at=now_local())
    db.add(row)
    await _commit(db)

    return serialize_materi(await _fetch(db, Materi, row.id, MATERI_OPTIONS, "Materi"))


@academic_router.get(
    "/materi/{materi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def materi_show(materi_id: int, db: DbSession, user: CurrentUser) -> dict:
    row = await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa.kelas_id is None or row.kelas_id != siswa.kelas_id:
            raise forbidden()

    return serialize_materi(row)


@academic_router.put(
    "/materi/{materi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/materi/{materi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def materi_update(materi_id: int, payload: MateriIn, db: DbSession) -> dict:
    row = await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)

    return serialize_materi(await _fetch(db, Materi, row.id, MATERI_OPTIONS, "Materi"))


@academic_router.delete(
    "/materi/{materi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def materi_destroy(materi_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")
    await db.delete(row)
    await _commit(db)

    return {"message": "Materi dihapus."}


@academic_router.post(
    "/materi/{materi_id}/upload",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def materi_upload(
    materi_id: int, db: DbSession, file: UploadFile = File(...)
) -> dict:
    """Unggah berkas materi dan perbarui `file_path`/`file_name`."""
    row = await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")
    file_path, file_name = await simpan_upload(file, "materi")
    row.file_path = file_path
    row.file_name = file_name
    row.updated_at = now_local()
    await _commit(db)

    return serialize_materi(
        await _fetch(db, Materi, row.id, MATERI_OPTIONS, "Materi")
    )


# ---------------------------------------------------------------------------
# Tugas
# ---------------------------------------------------------------------------


@academic_router.get(
    "/tugas", dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))]
)
async def tugas_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    kelas_id: int | None = None,
) -> dict:
    stmt = select(Tugas).options(*TUGAS_OPTIONS).order_by(Tugas.created_at.desc())

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa.kelas_id is None:
            return await paginate(
                db, _kosongkan(stmt, Tugas), request, 20, serialize_tugas
            )

        if kelas_id is not None and kelas_id != siswa.kelas_id:
            raise forbidden()

        stmt = stmt.where(Tugas.kelas_id == siswa.kelas_id)
    elif kelas_id is not None:
        stmt = stmt.where(Tugas.kelas_id == kelas_id)

    return await paginate(db, stmt, request, 20, serialize_tugas)


@academic_router.post(
    "/tugas",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def tugas_store(payload: TugasIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    if data.get("deadline") is not None:
        data["deadline"] = to_local_naive(data["deadline"])
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")

    row = Tugas(**data, created_at=now_local(), updated_at=now_local())
    db.add(row)
    await _commit(db)

    return serialize_tugas(await _fetch(db, Tugas, row.id, TUGAS_OPTIONS, "Tugas"))


@academic_router.get(
    "/tugas/{tugas_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def tugas_show(tugas_id: int, db: DbSession, user: CurrentUser) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_SHOW_OPTIONS, "Tugas")

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa.kelas_id is None or row.kelas_id != siswa.kelas_id:
            raise forbidden()

    return serialize_tugas(row, with_pengumpulan=True)


@academic_router.put(
    "/tugas/{tugas_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/tugas/{tugas_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def tugas_update(tugas_id: int, payload: TugasIn, db: DbSession) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_OPTIONS, "Tugas")
    data = payload.model_dump(exclude_unset=True)
    if data.get("deadline") is not None:
        data["deadline"] = to_local_naive(data["deadline"])
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)

    return serialize_tugas(await _fetch(db, Tugas, row.id, TUGAS_OPTIONS, "Tugas"))


@academic_router.delete(
    "/tugas/{tugas_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def tugas_destroy(tugas_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_OPTIONS, "Tugas")
    await db.delete(row)
    await _commit(db)

    return {"message": "Tugas dihapus."}


@academic_router.post(
    "/tugas/{tugas_id}/upload",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def tugas_upload(
    tugas_id: int, db: DbSession, file: UploadFile = File(...)
) -> dict:
    """Unggah berkas lampiran tugas dan perbarui `file_path`/`file_name`."""
    row = await _fetch(db, Tugas, tugas_id, TUGAS_OPTIONS, "Tugas")
    file_path, file_name = await simpan_upload(file, "tugas")
    row.file_path = file_path
    row.file_name = file_name
    row.updated_at = now_local()
    await _commit(db)

    return serialize_tugas(
        await _fetch(db, Tugas, row.id, TUGAS_OPTIONS, "Tugas")
    )


# ---------------------------------------------------------------------------
# Pengumpulan tugas
# ---------------------------------------------------------------------------


@academic_router.get(
    "/pengumpulan-tugas",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def pengumpulan_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    tugas_id: int | None = None,
    siswa_id: int | None = None,
) -> dict:
    stmt = (
        select(PengumpulanTugas)
        .options(*PENGUMPULAN_OPTIONS)
        .order_by(PengumpulanTugas.created_at.desc())
    )

    if tugas_id is not None:
        stmt = stmt.where(PengumpulanTugas.tugas_id == tugas_id)

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa_id is not None and siswa_id != siswa.id:
            raise forbidden()

        stmt = stmt.where(PengumpulanTugas.siswa_id == siswa.id)
    elif siswa_id is not None:
        stmt = stmt.where(PengumpulanTugas.siswa_id == siswa_id)

    return await paginate(db, stmt, request, 20, serialize_pengumpulan)


@academic_router.post(
    "/pengumpulan-tugas",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def pengumpulan_store(
    payload: PengumpulanTugasIn, db: DbSession, user: CurrentUser
) -> dict:
    data = payload.model_dump(exclude_unset=True)
    if data.get("waktu_kumpul") is not None:
        data["waktu_kumpul"] = to_local_naive(data["waktu_kumpul"])
    if data.get("dinilai_at") is not None:
        data["dinilai_at"] = to_local_naive(data["dinilai_at"])
    await _assert_exists(db, Tugas, data.get("tugas_id"), "tugas_id")
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
    await _assert_exists(db, User, data.get("dinilai_oleh"), "dinilai_oleh")

    tugas = await db.get(Tugas, data["tugas_id"])
    assert tugas is not None

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if data["siswa_id"] != siswa.id:
            raise forbidden()

        if siswa.kelas_id is None or tugas.kelas_id != siswa.kelas_id:
            raise forbidden()

        # Siswa tidak boleh menilai dirinya sendiri; nilai hanya dari guru.
        data["siswa_id"] = siswa.id
        data.setdefault("file_jawaban", "")
        data["waktu_kumpul"] = now_local()
        data["status"] = (
            "terlambat" if now_local() > tugas.deadline else "dikumpulkan"
        )
        data.pop("nilai", None)
        data.pop("catatan_guru", None)
        data.pop("dinilai_oleh", None)
        data.pop("dinilai_at", None)

    if data.get("nilai") is not None:
        data["nilai"] = Decimal(str(data["nilai"]))

    row = await db.scalar(
        select(PengumpulanTugas).where(
            PengumpulanTugas.tugas_id == data["tugas_id"],
            PengumpulanTugas.siswa_id == data["siswa_id"],
        )
    )

    if row is None:
        row = PengumpulanTugas(
            **data, created_at=now_local(), updated_at=now_local()
        )
        db.add(row)
    else:
        if user.role == "siswa" and row.status == "dinilai":
            raise forbidden()

        for key, value in data.items():
            setattr(row, key, value)
        row.updated_at = now_local()

    await _commit(db)

    return {"message": "Pengumpulan tugas disimpan."}


@academic_router.get(
    "/pengumpulan-tugas/{pengumpulan_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def pengumpulan_show(
    pengumpulan_id: int, db: DbSession, user: CurrentUser
) -> dict:
    row = await _fetch(
        db,
        PengumpulanTugas,
        pengumpulan_id,
        PENGUMPULAN_OPTIONS,
        "Pengumpulan tugas",
    )

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if row.siswa_id != siswa.id:
            raise forbidden()

    return serialize_pengumpulan(row)


@academic_router.put(
    "/pengumpulan-tugas/{pengumpulan_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/pengumpulan-tugas/{pengumpulan_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def pengumpulan_update(
    pengumpulan_id: int, payload: PengumpulanTugasIn, db: DbSession
) -> dict:
    row = await _fetch(
        db,
        PengumpulanTugas,
        pengumpulan_id,
        PENGUMPULAN_OPTIONS,
        "Pengumpulan tugas",
    )
    data = payload.model_dump(exclude_unset=True)
    if data.get("waktu_kumpul") is not None:
        data["waktu_kumpul"] = to_local_naive(data["waktu_kumpul"])
    if data.get("dinilai_at") is not None:
        data["dinilai_at"] = to_local_naive(data["dinilai_at"])
    await _assert_exists(db, Tugas, data.get("tugas_id"), "tugas_id")
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
    await _assert_exists(db, User, data.get("dinilai_oleh"), "dinilai_oleh")

    if data.get("nilai") is not None:
        data["nilai"] = Decimal(str(data["nilai"]))

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)

    return serialize_pengumpulan(
        await _fetch(
            db,
            PengumpulanTugas,
            row.id,
            PENGUMPULAN_OPTIONS,
            "Pengumpulan tugas",
        )
    )


@academic_router.patch(
    "/pengumpulan-tugas/{pengumpulan_id}/nilai",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def pengumpulan_nilai(
    pengumpulan_id: int,
    payload: NilaiTugasIn,
    db: DbSession,
    actor: CurrentUser,
) -> dict:
    """Beri nilai dan catatan untuk satu pengumpulan tugas."""
    row = await _fetch(
        db,
        PengumpulanTugas,
        pengumpulan_id,
        PENGUMPULAN_OPTIONS,
        "Pengumpulan tugas",
    )

    if actor.role == "guru":
        tugas = await db.get(Tugas, row.tugas_id)
        guru = await db.scalar(
            select(Guru).where(Guru.user_id == actor.id).limit(1)
        )

        if tugas is None or guru is None or tugas.guru_id != guru.id:
            raise forbidden()

    row.nilai = Decimal(str(payload.nilai))
    row.catatan_guru = payload.catatan_guru
    row.status = "dinilai"
    row.dinilai_oleh = actor.id
    row.dinilai_at = now_local()
    row.updated_at = now_local()
    await _commit(db)

    return serialize_pengumpulan(
        await _fetch(
            db,
            PengumpulanTugas,
            row.id,
            PENGUMPULAN_OPTIONS,
            "Pengumpulan tugas",
        )
    )


@academic_router.delete(
    "/pengumpulan-tugas/{pengumpulan_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def pengumpulan_destroy(pengumpulan_id: int, db: DbSession) -> dict:
    row = await _fetch(
        db, PengumpulanTugas, pengumpulan_id, PENGUMPULAN_OPTIONS, "Pengumpulan tugas"
    )
    await db.delete(row)
    await _commit(db)

    return {"message": "Pengumpulan tugas dihapus."}


@academic_router.post(
    "/pengumpulan-tugas/{pengumpulan_id}/upload",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def pengumpulan_upload(
    pengumpulan_id: int,
    db: DbSession,
    user: CurrentUser,
    file: UploadFile = File(...),
) -> dict:
    """Unggah berkas jawaban dan perbarui `file_jawaban`/`file_name`."""
    row = await _fetch(
        db,
        PengumpulanTugas,
        pengumpulan_id,
        PENGUMPULAN_OPTIONS,
        "Pengumpulan tugas",
    )

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if row.siswa_id != siswa.id:
            raise forbidden()

        if row.status == "dinilai":
            raise forbidden()

        tugas = await db.get(Tugas, row.tugas_id)

        if tugas is None:
            raise not_found("Tugas")

        row.status = (
            "terlambat" if now_local() > tugas.deadline else "dikumpulkan"
        )
        row.waktu_kumpul = now_local()

    file_path, file_name = await simpan_upload(file, "jawaban")
    row.file_jawaban = file_path
    row.file_name = file_name
    row.updated_at = now_local()
    await _commit(db)

    return serialize_pengumpulan(
        await _fetch(
            db,
            PengumpulanTugas,
            row.id,
            PENGUMPULAN_OPTIONS,
            "Pengumpulan tugas",
        )
    )


# ---------------------------------------------------------------------------
# Bank soal
# ---------------------------------------------------------------------------


async def _pastikan_siswa_kelas_12(db: AsyncSession, user: User) -> None:
    """Bank soal hanya untuk siswa kelas 12 (persiapan SNBT)."""
    siswa = await _siswa_milik_user(db, user)

    if siswa.kelas_id is None:
        raise forbidden()

    kelas = await db.get(Kelas, siswa.kelas_id)

    if kelas is None or kelas.tingkat != 12:
        raise forbidden()


@academic_router.get(
    "/bank-soal", dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))]
)
async def bank_soal_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    mata_pelajaran_id: int | None = None,
) -> dict:
    stmt = (
        select(BankSoal)
        .options(*BANK_SOAL_OPTIONS)
        .order_by(BankSoal.created_at.desc())
    )

    if mata_pelajaran_id is not None:
        stmt = stmt.where(BankSoal.mata_pelajaran_id == mata_pelajaran_id)

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)
        stmt = stmt.where(BankSoal.guru_id == guru.id)
    elif user.role == "siswa":
        await _pastikan_siswa_kelas_12(db, user)
        # Siswa hanya melihat soal yang benar-benar punya berkas unduhan.
        stmt = stmt.where(BankSoal.file_path.is_not(None))

    return await paginate(db, stmt, request, 20, serialize_bank_soal)


@academic_router.post(
    "/bank-soal",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def bank_soal_store(
    payload: BankSoalIn, db: DbSession, user: CurrentUser
) -> dict:
    data = payload.model_dump(exclude_unset=True)

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)
        data["guru_id"] = guru.id
    else:
        await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")

    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )

    row = BankSoal(**data, created_at=now_local(), updated_at=now_local())
    db.add(row)
    await _commit(db)

    return serialize_bank_soal(
        await _fetch(db, BankSoal, row.id, BANK_SOAL_OPTIONS, "Bank soal")
    )


async def _bank_soal_akses(
    db: AsyncSession, user: User, bank_soal_id: int
) -> BankSoal:
    row = await _fetch(
        db, BankSoal, bank_soal_id, BANK_SOAL_OPTIONS, "Bank soal"
    )

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if row.guru_id != guru.id:
            raise forbidden()
    elif user.role == "siswa":
        await _pastikan_siswa_kelas_12(db, user)

        if not row.file_path:
            raise not_found("Bank soal")

    return row


@academic_router.get(
    "/bank-soal/{bank_soal_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def bank_soal_show(
    bank_soal_id: int, db: DbSession, user: CurrentUser
) -> dict:
    return serialize_bank_soal(
        await _bank_soal_akses(db, user, bank_soal_id)
    )


@academic_router.put(
    "/bank-soal/{bank_soal_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/bank-soal/{bank_soal_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def bank_soal_update(
    bank_soal_id: int,
    payload: BankSoalIn,
    db: DbSession,
    user: CurrentUser,
) -> dict:
    row = await _bank_soal_akses(db, user, bank_soal_id)
    data = payload.model_dump(exclude_unset=True)

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)
        data["guru_id"] = guru.id
    else:
        await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")

    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)

    return serialize_bank_soal(
        await _fetch(db, BankSoal, row.id, BANK_SOAL_OPTIONS, "Bank soal")
    )


@academic_router.post(
    "/bank-soal/{bank_soal_id}/upload",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def bank_soal_upload(
    bank_soal_id: int,
    db: DbSession,
    user: CurrentUser,
    file: UploadFile = File(...),
) -> dict:
    """Unggah berkas PDF bank soal milik guru pemilik atau admin/akademik."""
    row = await _bank_soal_akses(db, user, bank_soal_id)
    file_path, file_name = await simpan_upload(file, "bank-soal", {".pdf"})
    row.file_path = file_path
    row.file_name = file_name
    row.updated_at = now_local()
    await _commit(db)

    return serialize_bank_soal(
        await _fetch(db, BankSoal, row.id, BANK_SOAL_OPTIONS, "Bank soal")
    )


@academic_router.delete(
    "/bank-soal/{bank_soal_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def bank_soal_destroy(
    bank_soal_id: int, db: DbSession, user: CurrentUser
) -> dict:
    row = await _bank_soal_akses(db, user, bank_soal_id)
    await db.delete(row)
    await _commit(db)

    return {"message": "Bank soal dihapus."}


# ---------------------------------------------------------------------------
# Nilai semester
# ---------------------------------------------------------------------------


@academic_router.get(
    "/nilai-semester",
    dependencies=[
        Depends(require_roles(*ACADEMIC_READ_ROLES, "orang_tua"))
    ],
)
async def nilai_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    siswa_id: int | None = None,
    tahun_ajaran_id: int | None = None,
) -> dict:
    stmt = (
        select(NilaiSemester)
        .options(*NILAI_OPTIONS)
        .order_by(NilaiSemester.created_at.desc())
    )

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa_id is not None and siswa_id != siswa.id:
            raise forbidden()

        stmt = stmt.where(NilaiSemester.siswa_id == siswa.id)
    elif user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak = await _anak_tertaut(db, orang_tua.id)

        if siswa_id is not None:
            if siswa_id not in anak:
                raise forbidden()

            anak = [siswa_id]

        stmt = stmt.where(NilaiSemester.siswa_id.in_(anak or [-1]))
    elif siswa_id is not None:
        stmt = stmt.where(NilaiSemester.siswa_id == siswa_id)

    if tahun_ajaran_id is not None:
        stmt = stmt.where(NilaiSemester.tahun_ajaran_id == tahun_ajaran_id)

    return await paginate(
        db, stmt, request, 20, lambda row: serialize_nilai(row, with_riwayat=False)
    )


@academic_router.post(
    "/nilai-semester",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def nilai_store(
    payload: NilaiSemesterIn, db: DbSession, actor: CurrentUser
) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")
    await _assert_exists(
        db, TahunAjaran, data.get("tahun_ajaran_id"), "tahun_ajaran_id"
    )

    nilai = Decimal(str(data["nilai"]))
    data["nilai"] = nilai
    row = NilaiSemester(**data, created_at=now_local(), updated_at=now_local())
    db.add(row)
    await db.flush()

    after = {key: _json_value(value) for key, value in data.items()}
    db.add(
        NilaiSemesterRiwayat(
            nilai_semester_id=row.id,
            diubah_oleh=actor.id,
            aksi="dibuat",
            perubahan={"data": {"lama": None, "baru": after}},
            created_at=now_local(),
        )
    )
    await _commit(db)

    return serialize_nilai(
        await _fetch(db, NilaiSemester, row.id, NILAI_SHOW_OPTIONS, "Nilai semester"),
        with_relations=False,
    )


@academic_router.get(
    "/nilai-semester/{nilai_id}",
    dependencies=[
        Depends(require_roles(*ACADEMIC_READ_ROLES, "orang_tua"))
    ],
)
async def nilai_show(nilai_id: int, db: DbSession, user: CurrentUser) -> dict:
    row = await _fetch(
        db, NilaiSemester, nilai_id, NILAI_SHOW_OPTIONS, "Nilai semester"
    )

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if row.siswa_id != siswa.id:
            raise forbidden()
    elif user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak = await _anak_tertaut(db, orang_tua.id)

        if row.siswa_id not in anak:
            raise forbidden()

    return serialize_nilai(row)


@academic_router.put(
    "/nilai-semester/{nilai_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/nilai-semester/{nilai_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def nilai_update(
    nilai_id: int, payload: NilaiSemesterIn, db: DbSession, actor: CurrentUser
) -> dict:
    row = await _fetch(
        db, NilaiSemester, nilai_id, NILAI_SHOW_OPTIONS, "Nilai semester"
    )
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")
    await _assert_exists(
        db, TahunAjaran, data.get("tahun_ajaran_id"), "tahun_ajaran_id"
    )

    data["nilai"] = Decimal(str(data["nilai"]))
    before = {key: _json_value(getattr(row, key)) for key in data}
    perubahan = {}

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    after = {key: _json_value(value) for key, value in data.items()}

    for key in data:
        if _str(before.get(key)) != _str(after.get(key)):
            perubahan[key] = {"lama": before.get(key), "baru": after.get(key)}

    db.add(
        NilaiSemesterRiwayat(
            nilai_semester_id=row.id,
            diubah_oleh=actor.id,
            aksi="diubah",
            perubahan=perubahan or [],
            created_at=now_local(),
        )
    )
    await _commit(db)

    return serialize_nilai(
        await _fetch(
            db, NilaiSemester, row.id, NILAI_SHOW_OPTIONS, "Nilai semester"
        ),
        with_relations=False,
    )


@academic_router.delete(
    "/nilai-semester/{nilai_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def nilai_destroy(nilai_id: int, db: DbSession) -> dict:
    row = await _fetch(
        db, NilaiSemester, nilai_id, NILAI_SHOW_OPTIONS, "Nilai semester"
    )
    await db.delete(row)
    await _commit(db)

    return {"message": "Nilai semester dihapus."}


# ---------------------------------------------------------------------------
# Absensi
# ---------------------------------------------------------------------------


async def _absensi_validasi(
    db: AsyncSession, user: User, jadwal_id: int, siswa_id: int
) -> tuple[Jadwal, Guru | None]:
    """Validasi jadwal/siswa absensi dan kepemilikan jadwal oleh guru."""
    jadwal = await db.get(Jadwal, jadwal_id)

    if jadwal is None:
        raise validation_error("jadwal_id", "The selected jadwal id is invalid.")

    guru = None

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if jadwal.guru_id != guru.id:
            raise forbidden()

    siswa = await db.get(Siswa, siswa_id)

    if siswa is None:
        raise validation_error("siswa_id", "The selected siswa id is invalid.")

    if siswa.kelas_id != jadwal.kelas_id:
        raise validation_error(
            "siswa_id", "Siswa bukan anggota kelas pada jadwal ini."
        )

    return jadwal, guru


@academic_router.post(
    "/absensi/bulk",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def absensi_bulk(
    payload: AbsensiBulkIn, db: DbSession, user: CurrentUser
) -> list[dict]:
    jadwal = await db.get(Jadwal, payload.jadwal_id)

    if jadwal is None:
        raise validation_error("jadwal_id", "The selected jadwal id is invalid.")

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if jadwal.guru_id != guru.id:
            raise forbidden()

    dilihat: set[int] = set()

    for index, item in enumerate(payload.items):
        if item.siswa_id in dilihat:
            raise validation_error(
                f"items.{index}.siswa_id",
                "Siswa tidak boleh muncul lebih dari sekali.",
            )

        dilihat.add(item.siswa_id)
        siswa = await db.get(Siswa, item.siswa_id)

        if siswa is None:
            raise validation_error(
                f"items.{index}.siswa_id",
                "The selected siswa id is invalid.",
            )

        if siswa.kelas_id != jadwal.kelas_id:
            raise validation_error(
                f"items.{index}.siswa_id",
                "Siswa bukan anggota kelas pada jadwal ini.",
            )

    hasil: list[Absensi] = []

    for item in payload.items:
        row = await db.scalar(
            select(Absensi).where(
                Absensi.jadwal_id == payload.jadwal_id,
                Absensi.siswa_id == item.siswa_id,
                Absensi.tanggal == payload.tanggal,
            )
        )

        if row is None:
            row = Absensi(
                jadwal_id=payload.jadwal_id,
                siswa_id=item.siswa_id,
                guru_id=jadwal.guru_id,
                tanggal=payload.tanggal,
                status_kehadiran=item.status_kehadiran,
                keterangan=item.keterangan,
                created_at=now_local(),
                updated_at=now_local(),
            )
            db.add(row)
        else:
            row.guru_id = jadwal.guru_id
            row.status_kehadiran = item.status_kehadiran
            row.keterangan = item.keterangan
            row.updated_at = now_local()

        hasil.append(row)

    await _commit(db)

    ids = [row.id for row in hasil]
    rows = (
        (
            await db.execute(
                select(Absensi)
                .options(selectinload(Absensi.siswa))
                .where(Absensi.id.in_(ids))
                .order_by(Absensi.id)
            )
        )
        .scalars()
        .unique()
        .all()
    )

    return [
        serialize_absensi(
            row,
            with_jadwal=False,
            with_siswa=True,
            with_guru=False,
        )
        for row in rows
    ]


@academic_router.get(
    "/absensi",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES, "orang_tua"))],
)
async def absensi_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    jadwal_id: int | None = None,
    tanggal: date | None = None,
    siswa_id: int | None = None,
) -> dict:
    stmt = (
        select(Absensi)
        .options(*ABSENSI_OPTIONS)
        .order_by(Absensi.tanggal.desc())
    )

    if jadwal_id is not None:
        stmt = stmt.where(Absensi.jadwal_id == jadwal_id)

    if tanggal is not None:
        stmt = stmt.where(Absensi.tanggal == tanggal)

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa_id is not None and siswa_id != siswa.id:
            raise forbidden()

        stmt = stmt.where(Absensi.siswa_id == siswa.id)
    elif user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if jadwal_id is not None:
            jadwal = await db.get(Jadwal, jadwal_id)

            if jadwal is None:
                raise not_found("Jadwal")

            if jadwal.guru_id != guru.id:
                raise forbidden()

        stmt = stmt.join(Jadwal, Jadwal.id == Absensi.jadwal_id).where(
            Jadwal.guru_id == guru.id
        )

        if siswa_id is not None:
            stmt = stmt.where(Absensi.siswa_id == siswa_id)
    elif user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak = await _anak_tertaut(db, orang_tua.id)

        if siswa_id is not None:
            if siswa_id not in anak:
                raise forbidden()

            stmt = stmt.where(Absensi.siswa_id == siswa_id)
        else:
            stmt = stmt.where(Absensi.siswa_id.in_(anak))
    elif siswa_id is not None:
        stmt = stmt.where(Absensi.siswa_id == siswa_id)

    return await paginate(db, stmt, request, 50, serialize_absensi)


@academic_router.post(
    "/absensi",
    status_code=201,
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def absensi_store(
    payload: AbsensiIn, db: DbSession, user: CurrentUser
) -> dict:
    data = payload.model_dump(exclude_unset=True)
    _, guru = await _absensi_validasi(
        db, user, data["jadwal_id"], data["siswa_id"]
    )

    if guru is not None:
        data["guru_id"] = guru.id
    else:
        await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")

    row = await db.scalar(
        select(Absensi).where(
            Absensi.jadwal_id == data["jadwal_id"],
            Absensi.siswa_id == data["siswa_id"],
            Absensi.tanggal == data["tanggal"],
        )
    )

    if row is None:
        row = Absensi(**data, created_at=now_local(), updated_at=now_local())
        db.add(row)
    else:
        row.guru_id = data["guru_id"]
        row.status_kehadiran = data["status_kehadiran"]
        row.keterangan = data.get("keterangan")
        row.updated_at = now_local()

    await _commit(db)

    row = await _fetch(
        db,
        Absensi,
        row.id,
        (selectinload(Absensi.siswa), selectinload(Absensi.jadwal)),
        "Absensi",
    )

    return serialize_absensi(
        row,
        with_jadwal=True,
        with_siswa=True,
        with_guru=False,
        jadwal_kelas=False,
        jadwal_mata_pelajaran=False,
    )


@academic_router.get(
    "/absensi/{absensi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_READ_ROLES))],
)
async def absensi_show(
    absensi_id: int, db: DbSession, user: CurrentUser
) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_SHOW_OPTIONS, "Absensi")

    if user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if row.siswa_id != siswa.id:
            raise forbidden()
    elif user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if row.jadwal is None or row.jadwal.guru_id != guru.id:
            raise forbidden()

    return serialize_absensi(
        row,
        with_jadwal=True,
        with_siswa=True,
        with_guru=True,
        jadwal_kelas=True,
        jadwal_mata_pelajaran=False,
    )


@academic_router.put(
    "/absensi/{absensi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
@academic_router.patch(
    "/absensi/{absensi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def absensi_update(
    absensi_id: int, payload: AbsensiIn, db: DbSession, user: CurrentUser
) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_OPTIONS, "Absensi")
    data = payload.model_dump(exclude_unset=True)
    _, guru = await _absensi_validasi(
        db, user, data["jadwal_id"], data["siswa_id"]
    )

    if guru is not None:
        data["guru_id"] = guru.id
    else:
        await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)

    row = await _fetch(
        db,
        Absensi,
        row.id,
        (selectinload(Absensi.siswa), selectinload(Absensi.jadwal)),
        "Absensi",
    )

    return serialize_absensi(
        row,
        with_jadwal=True,
        with_siswa=True,
        with_guru=False,
        jadwal_kelas=False,
        jadwal_mata_pelajaran=False,
    )


@academic_router.delete(
    "/absensi/{absensi_id}",
    dependencies=[Depends(require_roles(*ACADEMIC_WRITE_ROLES))],
)
async def absensi_destroy(
    absensi_id: int, db: DbSession, user: CurrentUser
) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_OPTIONS, "Absensi")

    if user.role == "guru":
        guru = await _guru_milik_user(db, user)

        if row.jadwal is None or row.jadwal.guru_id != guru.id:
            raise forbidden()

    await db.delete(row)
    await _commit(db)

    return {"message": "Absensi dihapus."}


# ---------------------------------------------------------------------------
# Tagihan
# ---------------------------------------------------------------------------


@finance_router.get(
    "/tagihan", dependencies=[Depends(require_roles(*TAGIHAN_READ_ROLES))]
)
async def tagihan_index(
    request: Request,
    db: DbSession,
    user: CurrentUser,
    siswa_id: int | None = None,
    status: str | None = None,
) -> dict:
    stmt = (
        select(Tagihan)
        .options(*TAGIHAN_INDEX_OPTIONS)
        .order_by(Tagihan.created_at.desc())
    )

    if user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak_ids = await _anak_tertaut(db, orang_tua.id)

        if siswa_id is not None and siswa_id not in anak_ids:
            raise forbidden()

        if not anak_ids:
            return await paginate(
                db,
                _kosongkan(stmt, Tagihan),
                request,
                20,
                lambda row: serialize_tagihan(row, with_transaksi=True),
            )

        stmt = stmt.where(Tagihan.siswa_id.in_(anak_ids))
    elif user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if siswa_id is not None and siswa_id != siswa.id:
            raise forbidden()

        stmt = stmt.where(Tagihan.siswa_id == siswa.id)
    elif siswa_id is not None:
        stmt = stmt.where(Tagihan.siswa_id == siswa_id)

    if status is not None:
        stmt = stmt.where(Tagihan.status == status)

    return await paginate(
        db,
        stmt,
        request,
        20,
        lambda row: serialize_tagihan(row, with_transaksi=True),
    )


@finance_router.post(
    "/tagihan",
    status_code=201,
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
async def tagihan_store(payload: TagihanStoreIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")

    siswa = await _fetch(
        db,
        Siswa,
        data["siswa_id"],
        (selectinload(Siswa.kelas),),
        "Siswa",
    )

    if siswa.kelas is None:
        raise validation_error("siswa_id", "Siswa belum memiliki kelas.")

    tahun_ajaran = await db.scalar(
        select(TahunAjaran).where(TahunAjaran.is_active.is_(True))
    )

    if tahun_ajaran is None:
        raise not_found("Tahun ajaran aktif")

    biaya = await db.scalar(
        select(BiayaSekolah).where(
            BiayaSekolah.tahun_ajaran_id == tahun_ajaran.id,
            BiayaSekolah.tingkat == siswa.kelas.tingkat,
            BiayaSekolah.jenis == data["jenis"],
        )
    )

    if biaya is None:
        raise not_found("Biaya sekolah")

    periode = (
        (data.get("periode") or now_local().strftime("%Y-%m"))
        if data["jenis"] == "spp"
        else data.get("periode")
    )
    row = await db.scalar(
        select(Tagihan).where(
            Tagihan.siswa_id == siswa.id,
            Tagihan.jenis == data["jenis"],
            Tagihan.periode == periode,
        )
    )

    if row is None:
        row = Tagihan(
            siswa_id=siswa.id,
            jenis=data["jenis"],
            periode=periode,
            nominal=biaya.nominal,
            jatuh_tempo=(now_local() + timedelta(days=10)).date(),
            status="belum",
            created_at=now_local(),
            updated_at=now_local(),
        )
        db.add(row)
        await _commit(db)

    return serialize_tagihan(
        await _fetch(db, Tagihan, row.id, TAGIHAN_INDEX_OPTIONS, "Tagihan")
    )


@finance_router.get(
    "/tagihan/{tagihan_id}",
    dependencies=[Depends(require_roles(*TAGIHAN_READ_ROLES))],
)
async def tagihan_show(
    tagihan_id: int, db: DbSession, user: CurrentUser
) -> dict:
    row = await _fetch(
        db, Tagihan, tagihan_id, TAGIHAN_SHOW_OPTIONS, "Tagihan"
    )

    if user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak_ids = await _anak_tertaut(db, orang_tua.id)

        if row.siswa_id not in anak_ids:
            raise forbidden()
    elif user.role == "siswa":
        siswa = await _siswa_milik_user(db, user)

        if row.siswa_id != siswa.id:
            raise forbidden()

    return serialize_tagihan(
        row,
        with_transaksi=True,
        with_override=True,
        transaksi_with_orang_tua=True,
    )


@finance_router.put(
    "/tagihan/{tagihan_id}",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
@finance_router.patch(
    "/tagihan/{tagihan_id}",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
async def tagihan_update(
    tagihan_id: int, payload: TagihanUpdateIn, db: DbSession, actor: CurrentUser
) -> dict:
    row = await _fetch(db, Tagihan, tagihan_id, TAGIHAN_INDEX_OPTIONS, "Tagihan")
    data = payload.model_dump(exclude_unset=True)
    row.status = data["status"]
    row.paid_at = now_local() if data["status"] == "lunas" else None
    row.dioverride_oleh = actor.id
    row.override_at = now_local()
    row.override_alasan = data.get("override_alasan")
    row.updated_at = now_local()
    await _commit(db)

    return serialize_tagihan(
        await _fetch(db, Tagihan, row.id, TAGIHAN_INDEX_OPTIONS, "Tagihan")
    )


@finance_router.delete(
    "/tagihan/{tagihan_id}",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
async def tagihan_destroy(tagihan_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Tagihan, tagihan_id, TAGIHAN_INDEX_OPTIONS, "Tagihan")
    await db.delete(row)
    await _commit(db)

    return {"message": "Tagihan dihapus."}


# ---------------------------------------------------------------------------
# Pembayaran
# ---------------------------------------------------------------------------


@finance_router.post(
    "/pembayaran",
    status_code=201,
    dependencies=[Depends(require_roles(*FINANCE_READ_ROLES))],
)
async def pembayaran_store(
    payload: PembayaranIn, db: DbSession, user: CurrentUser
) -> dict:
    data = payload.model_dump(exclude_unset=True)
    if data.get("expired_at") is not None:
        data["expired_at"] = to_local_naive(data["expired_at"])
    if data.get("paid_at") is not None:
        data["paid_at"] = to_local_naive(data["paid_at"])
    await _assert_exists(db, Tagihan, data.get("tagihan_id"), "tagihan_id")

    tagihan = await db.get(Tagihan, data["tagihan_id"])
    assert tagihan is not None

    if user.role == "orang_tua":
        orang_tua = await _orang_tua_milik_user(db, user)
        anak_ids = await _anak_tertaut(db, orang_tua.id)

        if tagihan.siswa_id not in anak_ids:
            raise forbidden()

        # Orang tua hanya boleh membuat transaksi pending untuk anaknya;
        # status lunas tetap ditentukan webhook/admin.
        data["orang_tua_id"] = orang_tua.id
        data["gross_amount"] = tagihan.nominal
        data["transaction_status"] = "pending"
        data["paid_at"] = None
    else:
        await _assert_exists(db, OrangTua, data.get("orang_tua_id"), "orang_tua_id")
        orang_tua = await db.get(OrangTua, data["orang_tua_id"])
        assert orang_tua is not None

    if data.get("order_id"):
        duplicate = await db.scalar(
            select(TransaksiPembayaran.id).where(
                TransaksiPembayaran.order_id == data["order_id"]
            )
        )
        if duplicate is not None:
            raise validation_error("order_id", "The order id has already been taken.")

    status = data.get("transaction_status") or "pending"
    row = TransaksiPembayaran(
        tagihan_id=tagihan.id,
        orang_tua_id=orang_tua.id,
        order_id=data.get("order_id") or f"INV-{tagihan.id}-{_now_epoch()}",
        midtrans_transaction_id=data.get("midtrans_transaction_id"),
        snap_token=data.get("snap_token"),
        gross_amount=data.get("gross_amount") or tagihan.nominal,
        payment_type=data.get("payment_type"),
        transaction_status=status,
        fraud_status=data.get("fraud_status"),
        midtrans_response=data.get("midtrans_response"),
        expired_at=data.get("expired_at") or (now_local() + timedelta(days=1)),
        paid_at=data.get("paid_at"),
        created_at=now_local(),
        updated_at=now_local(),
    )
    db.add(row)

    if status in ("settlement", "capture"):
        tagihan.status = "lunas"
        tagihan.paid_at = data.get("paid_at") or now_local()
        tagihan.updated_at = now_local()

    await _commit(db)

    row = await _fetch(
        db, TransaksiPembayaran, row.id, TRANSAKSI_OPTIONS, "Transaksi pembayaran"
    )

    return serialize_transaksi(row, with_orang_tua=True, with_tagihan=True)


async def _transaksi_pending_sama(
    db: AsyncSession, orang_tua_id: int, tagihan_ids: list[int]
) -> TransaksiPembayaran | None:
    """Cari transaksi pending dengan tagihan yang sama.

    Dipakai agar menekan tombol bayar dua kali tidak membuat dua transaksi
    Midtrans (mencegah pembayaran ganda).
    """
    rows = (
        (
            await db.execute(
                select(TransaksiPembayaran)
                .options(*TRANSAKSI_OPTIONS)
                .where(
                    TransaksiPembayaran.orang_tua_id == orang_tua_id,
                    TransaksiPembayaran.transaction_status == "pending",
                )
                .order_by(TransaksiPembayaran.id.desc())
            )
        )
        .scalars()
        .all()
    )
    target = set(tagihan_ids)
    sekarang = now_local()

    for row in rows:
        mentah = (
            row.midtrans_response
            if isinstance(row.midtrans_response, dict)
            else {}
        )

        if not mentah.get("redirect_url"):
            continue

        ids = mentah.get("tagihan_ids")

        if not isinstance(ids, list) or not ids:
            ids = [row.tagihan_id]

        if {int(item) for item in ids} != target:
            continue

        if row.expired_at is not None and row.expired_at <= sekarang:
            continue

        return row

    return None


@finance_router.get("/pembayaran/config")
async def pembayaran_config(user: CurrentUser) -> dict:
    """Konfigurasi pembayaran untuk frontend.

    Hanya berisi data publik. **Server key tidak pernah dikirim ke aplikasi**;
    `client_key` adalah kunci publik Midtrans yang aman dipakai di sisi klien.
    """
    if user.role != "orang_tua":
        raise forbidden()

    aktif = settings.midtrans_enabled

    return {
        "enabled": aktif,
        "client_key": settings.midtrans_client_key if aktif else "",
        "is_production": settings.midtrans_is_production,
        "finish_redirect_url": settings.midtrans_finish_redirect_url,
    }


@finance_router.post("/pembayaran/checkout", status_code=201)
async def pembayaran_checkout(
    payload: CheckoutPembayaranIn,
    db: DbSession,
    user: CurrentUser,
    response: Response,
) -> dict:
    """Buat satu transaksi Midtrans Snap untuk tagihan yang dipilih."""
    if user.role != "orang_tua":
        raise forbidden()

    tagihan_ids = list(dict.fromkeys(payload.tagihan_ids))
    rows = (
        (
            await db.execute(
                select(Tagihan)
                .options(
                    selectinload(Tagihan.siswa).selectinload(Siswa.kelas),
                )
                .where(Tagihan.id.in_(tagihan_ids))
            )
        )
        .scalars()
        .all()
    )

    if len(rows) != len(tagihan_ids):
        raise not_found("Tagihan")

    urutan = {tagihan_id: index for index, tagihan_id in enumerate(tagihan_ids)}
    rows = sorted(rows, key=lambda row: urutan.get(row.id, 0))

    orang_tua = await _orang_tua_milik_user(db, user)
    anak_ids = set(await _anak_tertaut(db, orang_tua.id))

    if any(row.siswa_id not in anak_ids for row in rows):
        raise forbidden()

    if any(row.status != "belum" for row in rows):
        raise validation_error(
            "tagihan_ids", "Tagihan yang sudah lunas tidak dapat dibayar."
        )

    total = sum(row.nominal for row in rows)

    transaksi_lama = await _transaksi_pending_sama(
        db, orang_tua.id, tagihan_ids
    )

    if transaksi_lama is not None:
        response.status_code = 200

        return serialize_transaksi(
            transaksi_lama, with_orang_tua=True, with_tagihan=True
        )

    order_id = f"INV-{now_local().strftime('%Y%m%d')}-{uuid4().hex[:6].upper()}"
    snap = await buat_transaksi_snap(
        order_id=order_id,
        gross_amount=total,
        item_details=[
            {
                "id": str(row.id),
                "price": row.nominal,
                "quantity": 1,
                "name": _label_tagihan(row)[:50],
            }
            for row in rows
        ],
        customer_details={
            "first_name": user.name,
            "email": user.email,
        },
    )

    row = TransaksiPembayaran(
        tagihan_id=rows[0].id,
        orang_tua_id=orang_tua.id,
        order_id=order_id,
        snap_token=snap.get("token"),
        gross_amount=total,
        transaction_status="pending",
        midtrans_response={
            "tagihan_ids": [item.id for item in rows],
            "redirect_url": snap.get("redirect_url"),
        },
        expired_at=now_local() + timedelta(hours=24),
        created_at=now_local(),
        updated_at=now_local(),
    )
    db.add(row)
    await _commit(db)

    row = await _fetch(
        db, TransaksiPembayaran, row.id, TRANSAKSI_OPTIONS, "Transaksi pembayaran"
    )

    return serialize_transaksi(row, with_orang_tua=True, with_tagihan=True)


@finance_router.post("/pembayaran/webhook")
async def pembayaran_webhook(payload: dict[str, Any], db: DbSession) -> dict:
    """Terima notifikasi Midtrans dan perbarui status transaksi + tagihan."""
    if not verifikasi_signature(payload):
        raise forbidden()

    order_id = str(payload.get("order_id") or "")
    row = await db.scalar(
        select(TransaksiPembayaran)
        .options(*TRANSAKSI_OPTIONS)
        .where(TransaksiPembayaran.order_id == order_id)
    )

    if row is None:
        raise not_found("Transaksi pembayaran")

    try:
        nominal_notifikasi = Decimal(str(payload.get("gross_amount") or ""))
    except ArithmeticError as error:
        raise forbidden() from error

    if nominal_notifikasi != Decimal(row.gross_amount):
        raise forbidden()

    status = str(
        payload.get("transaction_status") or row.transaction_status or "pending"
    )
    fraud_status = payload.get("fraud_status")
    lunas = status in ("settlement", "capture") and fraud_status in (
        None,
        "",
        "accept",
    )
    sekarang = now_local()

    # Notifikasi settlement yang berulang tidak boleh mengubah tanggal bayar.
    if (
        lunas
        and row.paid_at is not None
        and row.transaction_status in ("settlement", "capture")
    ):
        return {"message": "OK"}

    row.midtrans_transaction_id = (
        payload.get("transaction_id") or row.midtrans_transaction_id
    )
    row.payment_type = payload.get("payment_type") or row.payment_type
    row.transaction_status = status
    row.fraud_status = fraud_status
    row.updated_at = sekarang

    mentah = (
        dict(row.midtrans_response)
        if isinstance(row.midtrans_response, dict)
        else {}
    )
    mentah["notification"] = payload
    row.midtrans_response = mentah

    if lunas:
        row.paid_at = sekarang
        ids = mentah.get("tagihan_ids")

        if not isinstance(ids, list) or not ids:
            ids = [row.tagihan_id]

        tagihan_rows = (
            (
                await db.execute(
                    select(Tagihan).where(Tagihan.id.in_(ids))
                )
            )
            .scalars()
            .all()
        )

        for tagihan in tagihan_rows:
            if tagihan.status != "lunas":
                tagihan.status = "lunas"
                tagihan.paid_at = sekarang
                tagihan.updated_at = sekarang

    await _commit(db)

    return {"message": "OK"}


# ---------------------------------------------------------------------------
# Pengaturan website
# ---------------------------------------------------------------------------


@finance_router.get(
    "/pengaturan-website",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
async def pengaturan_website_show(db: DbSession) -> dict:
    row = await db.scalar(select(PengaturanWebsite).where(PengaturanWebsite.id == 1))

    if row is None:
        row = PengaturanWebsite(
            id=1, nama_website="ScholaNexa", created_at=now_local(), updated_at=now_local()
        )
        db.add(row)
        await _commit(db)

    return serialize_pengaturan(row)


@finance_router.put(
    "/pengaturan-website",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
@finance_router.patch(
    "/pengaturan-website",
    dependencies=[Depends(require_roles(*FINANCE_WRITE_ROLES))],
)
async def pengaturan_website_update(
    payload: PengaturanWebsiteIn, db: DbSession
) -> dict:
    data = payload.model_dump(exclude_unset=True)
    row = await db.scalar(select(PengaturanWebsite).where(PengaturanWebsite.id == 1))

    if row is None:
        row = PengaturanWebsite(
            id=1,
            nama_website=data.get("nama_website", "ScholaNexa"),
            created_at=now_local(),
            updated_at=now_local(),
        )
        db.add(row)

    for key, value in data.items():
        setattr(row, key, value)

    row.updated_at = now_local()
    await _commit(db)
    await db.refresh(row)

    return serialize_pengaturan(row)
