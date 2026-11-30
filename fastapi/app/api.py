from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from typing import Annotated, Any

from fastapi import APIRouter, Depends, Request
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from .activity import log_activity
from .database import get_db
from .errors import ApiError, not_found, validation_error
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
    LoginIn,
    MateriIn,
    NilaiSemesterIn,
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
    serialize_transaksi,
    serialize_tugas,
    serialize_user,
)
from .utils import now_local

DbSession = Annotated[AsyncSession, Depends(get_db)]

auth_router = APIRouter(prefix="/auth", tags=["auth"])
academic_router = APIRouter(
    dependencies=[Depends(require_roles("admin", "akademik", "guru"))]
)
finance_router = APIRouter(dependencies=[Depends(require_roles("admin", "akademik"))])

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
        raise ApiError(401, "Email atau password salah.")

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
# Materi
# ---------------------------------------------------------------------------


@academic_router.get("/materi")
async def materi_index(
    request: Request,
    db: DbSession,
    kelas_id: int | None = None,
    mata_pelajaran_id: int | None = None,
) -> dict:
    stmt = select(Materi).options(*MATERI_OPTIONS).order_by(Materi.created_at.desc())

    if kelas_id is not None:
        stmt = stmt.where(Materi.kelas_id == kelas_id)

    if mata_pelajaran_id is not None:
        stmt = stmt.where(Materi.mata_pelajaran_id == mata_pelajaran_id)

    return await paginate(db, stmt, request, 20, serialize_materi)


@academic_router.post("/materi", status_code=201)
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


@academic_router.get("/materi/{materi_id}")
async def materi_show(materi_id: int, db: DbSession) -> dict:
    return serialize_materi(
        await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")
    )


@academic_router.put("/materi/{materi_id}")
@academic_router.patch("/materi/{materi_id}")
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


@academic_router.delete("/materi/{materi_id}")
async def materi_destroy(materi_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Materi, materi_id, MATERI_OPTIONS, "Materi")
    await db.delete(row)
    await _commit(db)

    return {"message": "Materi dihapus."}


# ---------------------------------------------------------------------------
# Tugas
# ---------------------------------------------------------------------------


@academic_router.get("/tugas")
async def tugas_index(
    request: Request, db: DbSession, kelas_id: int | None = None
) -> dict:
    stmt = select(Tugas).options(*TUGAS_OPTIONS).order_by(Tugas.created_at.desc())

    if kelas_id is not None:
        stmt = stmt.where(Tugas.kelas_id == kelas_id)

    return await paginate(db, stmt, request, 20, serialize_tugas)


@academic_router.post("/tugas", status_code=201)
async def tugas_store(payload: TugasIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Guru, data.get("guru_id"), "guru_id")
    await _assert_exists(
        db, MataPelajaran, data.get("mata_pelajaran_id"), "mata_pelajaran_id"
    )
    await _assert_exists(db, Kelas, data.get("kelas_id"), "kelas_id")

    row = Tugas(**data, created_at=now_local(), updated_at=now_local())
    db.add(row)
    await _commit(db)

    return serialize_tugas(await _fetch(db, Tugas, row.id, TUGAS_OPTIONS, "Tugas"))


@academic_router.get("/tugas/{tugas_id}")
async def tugas_show(tugas_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_SHOW_OPTIONS, "Tugas")

    return serialize_tugas(row, with_pengumpulan=True)


@academic_router.put("/tugas/{tugas_id}")
@academic_router.patch("/tugas/{tugas_id}")
async def tugas_update(tugas_id: int, payload: TugasIn, db: DbSession) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_OPTIONS, "Tugas")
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

    return serialize_tugas(await _fetch(db, Tugas, row.id, TUGAS_OPTIONS, "Tugas"))


@academic_router.delete("/tugas/{tugas_id}")
async def tugas_destroy(tugas_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Tugas, tugas_id, TUGAS_OPTIONS, "Tugas")
    await db.delete(row)
    await _commit(db)

    return {"message": "Tugas dihapus."}


# ---------------------------------------------------------------------------
# Pengumpulan tugas
# ---------------------------------------------------------------------------


@academic_router.get("/pengumpulan-tugas")
async def pengumpulan_index(
    request: Request,
    db: DbSession,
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

    if siswa_id is not None:
        stmt = stmt.where(PengumpulanTugas.siswa_id == siswa_id)

    return await paginate(db, stmt, request, 20, serialize_pengumpulan)


@academic_router.post("/pengumpulan-tugas")
async def pengumpulan_store(payload: PengumpulanTugasIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Tugas, data.get("tugas_id"), "tugas_id")
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
    await _assert_exists(db, User, data.get("dinilai_oleh"), "dinilai_oleh")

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
        for key, value in data.items():
            setattr(row, key, value)
        row.updated_at = now_local()

    await _commit(db)

    return {"message": "Pengumpulan tugas disimpan."}


@academic_router.get("/pengumpulan-tugas/{pengumpulan_id}")
async def pengumpulan_show(pengumpulan_id: int, db: DbSession) -> dict:
    return serialize_pengumpulan(
        await _fetch(
            db,
            PengumpulanTugas,
            pengumpulan_id,
            PENGUMPULAN_OPTIONS,
            "Pengumpulan tugas",
        )
    )


@academic_router.put("/pengumpulan-tugas/{pengumpulan_id}")
@academic_router.patch("/pengumpulan-tugas/{pengumpulan_id}")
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


@academic_router.delete("/pengumpulan-tugas/{pengumpulan_id}")
async def pengumpulan_destroy(pengumpulan_id: int, db: DbSession) -> dict:
    row = await _fetch(
        db, PengumpulanTugas, pengumpulan_id, PENGUMPULAN_OPTIONS, "Pengumpulan tugas"
    )
    await db.delete(row)
    await _commit(db)

    return {"message": "Pengumpulan tugas dihapus."}


# ---------------------------------------------------------------------------
# Bank soal
# ---------------------------------------------------------------------------


@academic_router.get("/bank-soal")
async def bank_soal_index(
    request: Request, db: DbSession, mata_pelajaran_id: int | None = None
) -> dict:
    stmt = (
        select(BankSoal)
        .options(*BANK_SOAL_OPTIONS)
        .order_by(BankSoal.created_at.desc())
    )

    if mata_pelajaran_id is not None:
        stmt = stmt.where(BankSoal.mata_pelajaran_id == mata_pelajaran_id)

    return await paginate(db, stmt, request, 20, serialize_bank_soal)


@academic_router.post("/bank-soal", status_code=201)
async def bank_soal_store(payload: BankSoalIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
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


@academic_router.get("/bank-soal/{bank_soal_id}")
async def bank_soal_show(bank_soal_id: int, db: DbSession) -> dict:
    return serialize_bank_soal(
        await _fetch(db, BankSoal, bank_soal_id, BANK_SOAL_OPTIONS, "Bank soal")
    )


@academic_router.put("/bank-soal/{bank_soal_id}")
@academic_router.patch("/bank-soal/{bank_soal_id}")
async def bank_soal_update(
    bank_soal_id: int, payload: BankSoalIn, db: DbSession
) -> dict:
    row = await _fetch(db, BankSoal, bank_soal_id, BANK_SOAL_OPTIONS, "Bank soal")
    data = payload.model_dump(exclude_unset=True)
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


@academic_router.delete("/bank-soal/{bank_soal_id}")
async def bank_soal_destroy(bank_soal_id: int, db: DbSession) -> dict:
    row = await _fetch(db, BankSoal, bank_soal_id, BANK_SOAL_OPTIONS, "Bank soal")
    await db.delete(row)
    await _commit(db)

    return {"message": "Bank soal dihapus."}


# ---------------------------------------------------------------------------
# Nilai semester
# ---------------------------------------------------------------------------


@academic_router.get("/nilai-semester")
async def nilai_index(
    request: Request,
    db: DbSession,
    siswa_id: int | None = None,
    tahun_ajaran_id: int | None = None,
) -> dict:
    stmt = (
        select(NilaiSemester)
        .options(*NILAI_OPTIONS)
        .order_by(NilaiSemester.created_at.desc())
    )

    if siswa_id is not None:
        stmt = stmt.where(NilaiSemester.siswa_id == siswa_id)

    if tahun_ajaran_id is not None:
        stmt = stmt.where(NilaiSemester.tahun_ajaran_id == tahun_ajaran_id)

    return await paginate(
        db, stmt, request, 20, lambda row: serialize_nilai(row, with_riwayat=False)
    )


@academic_router.post("/nilai-semester", status_code=201)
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


@academic_router.get("/nilai-semester/{nilai_id}")
async def nilai_show(nilai_id: int, db: DbSession) -> dict:
    return serialize_nilai(
        await _fetch(
            db, NilaiSemester, nilai_id, NILAI_SHOW_OPTIONS, "Nilai semester"
        )
    )


@academic_router.put("/nilai-semester/{nilai_id}")
@academic_router.patch("/nilai-semester/{nilai_id}")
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


@academic_router.delete("/nilai-semester/{nilai_id}")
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


@academic_router.post("/absensi/bulk", status_code=201)
async def absensi_bulk(payload: AbsensiBulkIn, db: DbSession) -> list[dict]:
    await _assert_exists(db, Jadwal, payload.jadwal_id, "jadwal_id")

    for index, item in enumerate(payload.items):
        await _assert_exists(
            db, Siswa, item.siswa_id, f"items.{index}.siswa_id"
        )

    jadwal = await db.get(Jadwal, payload.jadwal_id)
    assert jadwal is not None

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


@academic_router.get("/absensi")
async def absensi_index(
    request: Request,
    db: DbSession,
    jadwal_id: int | None = None,
    tanggal: date | None = None,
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

    return await paginate(db, stmt, request, 50, serialize_absensi)


@academic_router.post("/absensi", status_code=201)
async def absensi_store(payload: AbsensiIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Jadwal, data.get("jadwal_id"), "jadwal_id")
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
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


@academic_router.get("/absensi/{absensi_id}")
async def absensi_show(absensi_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_SHOW_OPTIONS, "Absensi")

    return serialize_absensi(
        row,
        with_jadwal=True,
        with_siswa=True,
        with_guru=True,
        jadwal_kelas=True,
        jadwal_mata_pelajaran=False,
    )


@academic_router.put("/absensi/{absensi_id}")
@academic_router.patch("/absensi/{absensi_id}")
async def absensi_update(absensi_id: int, payload: AbsensiIn, db: DbSession) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_OPTIONS, "Absensi")
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Jadwal, data.get("jadwal_id"), "jadwal_id")
    await _assert_exists(db, Siswa, data.get("siswa_id"), "siswa_id")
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


@academic_router.delete("/absensi/{absensi_id}")
async def absensi_destroy(absensi_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Absensi, absensi_id, ABSENSI_OPTIONS, "Absensi")
    await db.delete(row)
    await _commit(db)

    return {"message": "Absensi dihapus."}


# ---------------------------------------------------------------------------
# Tagihan
# ---------------------------------------------------------------------------


@finance_router.get("/tagihan")
async def tagihan_index(
    request: Request,
    db: DbSession,
    siswa_id: int | None = None,
    status: str | None = None,
) -> dict:
    stmt = (
        select(Tagihan)
        .options(*TAGIHAN_INDEX_OPTIONS)
        .order_by(Tagihan.created_at.desc())
    )

    if siswa_id is not None:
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


@finance_router.post("/tagihan", status_code=201)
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


@finance_router.get("/tagihan/{tagihan_id}")
async def tagihan_show(tagihan_id: int, db: DbSession) -> dict:
    return serialize_tagihan(
        await _fetch(db, Tagihan, tagihan_id, TAGIHAN_SHOW_OPTIONS, "Tagihan"),
        with_transaksi=True,
        with_override=True,
        transaksi_with_orang_tua=True,
    )


@finance_router.put("/tagihan/{tagihan_id}")
@finance_router.patch("/tagihan/{tagihan_id}")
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


@finance_router.delete("/tagihan/{tagihan_id}")
async def tagihan_destroy(tagihan_id: int, db: DbSession) -> dict:
    row = await _fetch(db, Tagihan, tagihan_id, TAGIHAN_INDEX_OPTIONS, "Tagihan")
    await db.delete(row)
    await _commit(db)

    return {"message": "Tagihan dihapus."}


# ---------------------------------------------------------------------------
# Pembayaran
# ---------------------------------------------------------------------------


@finance_router.post("/pembayaran", status_code=201)
async def pembayaran_store(payload: PembayaranIn, db: DbSession) -> dict:
    data = payload.model_dump(exclude_unset=True)
    await _assert_exists(db, Tagihan, data.get("tagihan_id"), "tagihan_id")
    await _assert_exists(db, OrangTua, data.get("orang_tua_id"), "orang_tua_id")

    tagihan = await db.get(Tagihan, data["tagihan_id"])
    orang_tua = await db.get(OrangTua, data["orang_tua_id"])
    assert tagihan is not None and orang_tua is not None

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


# ---------------------------------------------------------------------------
# Pengaturan website
# ---------------------------------------------------------------------------


@finance_router.get("/pengaturan-website")
async def pengaturan_website_show(db: DbSession) -> dict:
    row = await db.scalar(select(PengaturanWebsite).where(PengaturanWebsite.id == 1))

    if row is None:
        row = PengaturanWebsite(
            id=1, nama_website="ScholaNexa", created_at=now_local(), updated_at=now_local()
        )
        db.add(row)
        await _commit(db)

    return serialize_pengaturan(row)


@finance_router.put("/pengaturan-website")
@finance_router.patch("/pengaturan-website")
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
