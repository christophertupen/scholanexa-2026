import hashlib
import hmac
import re
import secrets
from datetime import timedelta
from email.message import EmailMessage
from email.utils import formataddr
from typing import Annotated

import aiosmtplib
from fastapi import APIRouter, Depends, Request
from sqlalchemy import delete, func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from .activity import USER_MODEL, log_activity
from .config import settings
from .database import get_db
from .errors import ApiError, validation_error
from .models import (
    ApiSession,
    EmailOtp,
    ModelHasRole,
    OrangTua,
    Role,
    Siswa,
    SiswaOrangTua,
    TransaksiPembayaran,
    User,
)
from .ratelimit import limiter
from .schemas import (
    ChangeEmailRequestIn,
    ChangeEmailVerifyIn,
    RegisterIn,
    ResendOtpIn,
    VerifyOtpIn,
)
from .security import CurrentUser, build_login_response, password_hasher
from .serializers import serialize_user
from .utils import now_local

DbSession = Annotated[AsyncSession, Depends(get_db)]

auth_register_router = APIRouter(prefix="/auth", tags=["auth"])

OTP_PURPOSE = "registrasi"
OTP_PURPOSE_GANTI_EMAIL = "ganti_email"
OTP_TTL_SECONDS = 300
OTP_MAX_ATTEMPTS = 3
OTP_RESEND_SECONDS = 60

PUBLIC_ROLES = {"siswa", "orang_tua"}
EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
CODE_PATTERN = re.compile(r"^\d{6}$")


def _normalize_email(value: str) -> str:
    return value.strip().lower()


def _hash_otp(user_id: int, purpose: str, code: str) -> str:
    message = f"{user_id}:{purpose}:{code}".encode()
    secret = settings.otp_signing_secret.encode()

    return hmac.new(secret, message, hashlib.sha256).hexdigest()


def _otp_matches(user_id: int, purpose: str, code: str, stored: str) -> bool:
    return hmac.compare_digest(_hash_otp(user_id, purpose, code), stored)


def _generate_code() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"


async def send_otp_email(
    to_email: str, name: str, code: str, *, konteks: str = "verifikasi email"
) -> None:
    text = (
        f"Halo {name},\n\n"
        f"Kode {konteks} ScholaNexa Anda adalah: {code}\n"
        f"Kode berlaku {OTP_TTL_SECONDS // 60} menit dan hanya dapat dipakai sekali.\n\n"
        "Jika Anda tidak merasa melakukan permintaan ini, abaikan email ini."
    )
    html = (
        f"<p>Halo {name},</p>"
        f"<p>Kode {konteks} ScholaNexa Anda adalah:</p>"
        f"<p style=\"font-size:28px;font-weight:bold;letter-spacing:6px\">{code}</p>"
        f"<p>Kode berlaku {OTP_TTL_SECONDS // 60} menit dan hanya dapat dipakai sekali.</p>"
        "<p>Jika Anda tidak merasa melakukan permintaan ini, abaikan email ini.</p>"
    )

    message = EmailMessage()
    message["From"] = formataddr((settings.mail_from_name, settings.mail_from_address))
    message["To"] = to_email
    message["Subject"] = f"Kode {konteks.title()} ScholaNexa"
    message.set_content(text)
    message.add_alternative(html, subtype="html")

    await aiosmtplib.send(
        message,
        hostname=settings.smtp_host,
        port=settings.smtp_port,
        username=settings.smtp_user or None,
        password=settings.smtp_password or None,
        start_tls=settings.smtp_starttls,
        use_tls=False,
    )


async def _cleanup_unfinished(db: AsyncSession, user: User) -> None:
    """Hapus sisa pendaftaran yang belum selesai agar bisa didaftarkan ulang."""
    parent_ids = list(
        (await db.scalars(select(OrangTua.id).where(OrangTua.user_id == user.id))).all()
    )

    if parent_ids:
        await db.execute(
            delete(SiswaOrangTua).where(SiswaOrangTua.orang_tua_id.in_(parent_ids))
        )

        # Jangan hapus orang_tua yang sudah dipakai transaksi pembayaran
        # (FK transaksi_pembayaran.orang_tua_id); cukup lepaskan dari user.
        used_ids = set(
            (
                await db.scalars(
                    select(TransaksiPembayaran.orang_tua_id).where(
                        TransaksiPembayaran.orang_tua_id.in_(parent_ids)
                    )
                )
            ).all()
        )

        if used_ids:
            await db.execute(
                update(OrangTua)
                .where(OrangTua.id.in_(used_ids))
                .values(user_id=None, updated_at=now_local())
            )

        deletable_ids = [
            parent_id for parent_id in parent_ids if parent_id not in used_ids
        ]

        if deletable_ids:
            await db.execute(delete(OrangTua).where(OrangTua.id.in_(deletable_ids)))

    await db.execute(
        update(Siswa).where(Siswa.user_id == user.id).values(user_id=None)
    )
    await db.execute(delete(EmailOtp).where(EmailOtp.user_id == user.id))
    await db.execute(delete(ApiSession).where(ApiSession.user_id == user.id))
    await db.execute(
        delete(ModelHasRole).where(
            ModelHasRole.model_type == USER_MODEL,
            ModelHasRole.model_id == user.id,
        )
    )
    await db.delete(user)
    await db.flush()


async def _sync_spatie_role(db: AsyncSession, user: User) -> None:
    role_id = await db.scalar(
        select(Role.id).where(Role.name == user.role, Role.guard_name == "web")
    )

    if role_id is None:
        return

    exists = await db.scalar(
        select(ModelHasRole.role_id).where(
            ModelHasRole.model_type == USER_MODEL,
            ModelHasRole.model_id == user.id,
            ModelHasRole.role_id == role_id,
        )
    )

    if exists is None:
        db.add(
            ModelHasRole(
                role_id=role_id,
                model_type=USER_MODEL,
                model_id=user.id,
            )
        )


async def _latest_otp(
    db: AsyncSession, user_id: int, purpose: str = OTP_PURPOSE
) -> EmailOtp | None:
    return await db.scalar(
        select(EmailOtp)
        .where(
            EmailOtp.user_id == user_id,
            EmailOtp.purpose == purpose,
            EmailOtp.consumed_at.is_(None),
        )
        .order_by(EmailOtp.id.desc())
    )


async def _store_otp(
    db: AsyncSession,
    user: User,
    purpose: str = OTP_PURPOSE,
    email_target: str | None = None,
) -> tuple[EmailOtp, str]:
    now = now_local()
    await db.execute(
        delete(EmailOtp).where(
            EmailOtp.user_id == user.id,
            EmailOtp.purpose == purpose,
            EmailOtp.consumed_at.is_(None),
        )
    )

    code = _generate_code()
    otp = EmailOtp(
        user_id=user.id,
        purpose=purpose,
        email_target=email_target or user.email,
        code_hash=_hash_otp(user.id, purpose, code),
        expires_at=now + timedelta(seconds=OTP_TTL_SECONDS),
        attempts=0,
        last_sent_at=now,
        created_at=now,
        updated_at=now,
    )
    db.add(otp)

    return otp, code


@auth_register_router.post("/register", status_code=201)
async def register(payload: RegisterIn, db: DbSession, request: Request) -> dict:
    limiter.check(request, "register", 10)

    role = payload.role.strip()
    email = _normalize_email(payload.email)
    name = payload.name.strip()
    nis = payload.nis.strip()

    if role not in PUBLIC_ROLES:
        raise validation_error(
            "role", "Registrasi publik hanya untuk role siswa atau orang_tua."
        )

    if len(payload.password) < 8:
        raise validation_error("password", "Password minimal 8 karakter.")

    if payload.password != payload.password_confirmation:
        raise validation_error(
            "password_confirmation", "Konfirmasi password tidak cocok."
        )

    if not EMAIL_PATTERN.match(email):
        raise validation_error("email", "Format email tidak valid.")

    if not name:
        raise validation_error("name", "Nama wajib diisi.")

    siswa = await db.scalar(select(Siswa).where(Siswa.nis == nis))

    if siswa is None:
        raise validation_error("nis", "NIS tidak terdaftar.")

    existing = await db.scalar(
        select(User).where(func.lower(User.email) == email)
    )
    owner = None

    if siswa.user_id is not None:
        owner = await db.get(User, siswa.user_id)

    if existing is not None and (
        existing.email_verified_at is not None or existing.is_active
    ):
        raise validation_error("email", "Email sudah terdaftar.")

    if role == "siswa" and owner is not None and (
        owner.email_verified_at is not None or owner.is_active
    ):
        raise validation_error("nis", "NIS sudah memiliki akun terverifikasi.")

    # Bersihkan pendaftaran lama yang belum selesai (email atau NIS yang sama).
    to_cleanup: dict[int, User] = {}

    if existing is not None:
        to_cleanup[existing.id] = existing

    if (
        owner is not None
        and owner.email_verified_at is None
        and not owner.is_active
    ):
        to_cleanup[owner.id] = owner

    for stale in to_cleanup.values():
        await _cleanup_unfinished(db, stale)

    await db.refresh(siswa)

    now = now_local()
    user = User(
        name=name,
        email=email,
        password=password_hasher.hash(payload.password),
        role=role,
        is_active=False,
        created_at=now,
        updated_at=now,
    )
    db.add(user)
    await db.flush()

    await _sync_spatie_role(db, user)

    if role == "siswa":
        siswa.user_id = user.id
        siswa.updated_at = now
    else:
        orang_tua = OrangTua(
            user_id=user.id,
            nama=name,
            created_at=now,
            updated_at=now,
        )
        db.add(orang_tua)
        await db.flush()
        db.add(
            SiswaOrangTua(
                siswa_id=siswa.id,
                orang_tua_id=orang_tua.id,
                status="active",
                linked_via="nis",
                created_at=now,
                updated_at=now,
            )
        )

    otp, code = await _store_otp(db, user)
    await db.commit()

    email_sent = True

    try:
        await send_otp_email(email, name, code)
    except Exception:  # noqa: BLE001 - pendaftaran tetap berhasil
        email_sent = False

    await log_activity(
        db,
        aksi="registrasi",
        deskripsi=f"Registrasi akun {role} baru: {email}",
        user_id=user.id,
        role=role,
        request=request,
        subject_type=USER_MODEL,
        subject_id=user.id,
        properties={"email": email, "role": role, "email_sent": email_sent},
    )

    return {
        "email": email,
        "otp_expires_in": OTP_TTL_SECONDS,
        "message": (
            "Registrasi berhasil. Silakan verifikasi kode OTP yang dikirim ke email."
            if email_sent
            else "Registrasi berhasil. Email gagal dikirim, silakan minta kode ulang."
        ),
        "email_sent": email_sent,
    }


@auth_register_router.post("/verify-otp")
async def verify_otp(
    payload: VerifyOtpIn, db: DbSession, request: Request
) -> dict:
    limiter.check(request, "verify", 10)

    email = _normalize_email(payload.email)
    code = payload.code.strip()

    if not CODE_PATTERN.match(code):
        raise validation_error("code", "Kode OTP harus 6 digit angka.")

    user = await db.scalar(select(User).where(func.lower(User.email) == email))

    if user is None or user.email_verified_at is not None:
        raise validation_error(
            "email", "Kode OTP tidak valid atau sudah kedaluwarsa."
        )

    otp = await _latest_otp(db, user.id)
    now = now_local()

    if otp is None or otp.expires_at <= now:
        raise validation_error(
            "email", "Kode OTP tidak valid atau sudah kedaluwarsa."
        )

    if otp.attempts >= OTP_MAX_ATTEMPTS:
        raise ApiError(
            429,
            "Terlalu banyak percobaan. Silakan minta kode OTP baru.",
        )

    if not _otp_matches(user.id, OTP_PURPOSE, code, otp.code_hash):
        otp.attempts += 1
        otp.updated_at = now
        await db.commit()
        raise validation_error("code", "Kode OTP salah.")

    otp.consumed_at = now
    otp.updated_at = now
    user.email_verified_at = now
    user.is_active = True
    user.updated_at = now
    await db.commit()

    await log_activity(
        db,
        aksi="verifikasi_otp",
        deskripsi=f"Akun {email} berhasil diverifikasi.",
        user_id=user.id,
        role=user.role,
        request=request,
        subject_type=USER_MODEL,
        subject_id=user.id,
    )

    return await build_login_response(db, user, request)


@auth_register_router.post("/resend-otp")
async def resend_otp(
    payload: ResendOtpIn, db: DbSession, request: Request
) -> dict:
    limiter.check(request, "resend", 5)

    email = _normalize_email(payload.email)
    generic = {
        "message": (
            "Jika email terdaftar dan belum terverifikasi, kode OTP baru "
            "telah dikirim."
        )
    }

    user = await db.scalar(select(User).where(func.lower(User.email) == email))

    if user is None or user.email_verified_at is not None:
        return generic

    otp = await _latest_otp(db, user.id)
    now = now_local()

    if otp is not None and otp.last_sent_at is not None:
        elapsed = (now - otp.last_sent_at).total_seconds()

        if elapsed < OTP_RESEND_SECONDS:
            remaining = int(OTP_RESEND_SECONDS - elapsed) + 1
            raise ApiError(
                429,
                f"Tunggu {remaining} detik sebelum meminta kode lagi.",
            )

    otp, code = await _store_otp(db, user)
    await db.commit()

    try:
        await send_otp_email(email, user.name, code)
    except Exception:  # noqa: BLE001 - respons tetap generik
        pass

    await log_activity(
        db,
        aksi="kirim_ulang_otp",
        deskripsi=f"Kode OTP dikirim ulang untuk {email}.",
        user_id=user.id,
        role=user.role,
        request=request,
        subject_type=USER_MODEL,
        subject_id=user.id,
    )

    return generic


# ---------------------------------------------------------------------------
# Ganti email dengan verifikasi OTP
# ---------------------------------------------------------------------------


@auth_register_router.post("/change-email/request")
async def change_email_request(
    payload: ChangeEmailRequestIn,
    user: CurrentUser,
    db: DbSession,
    request: Request,
) -> dict:
    """Kirim kode OTP ke email baru yang diminta pengguna yang sudah login."""
    limiter.check(request, "change_email_request", 5)

    email = _normalize_email(payload.email)
    email_sekarang = _normalize_email(user.email)

    if not EMAIL_PATTERN.match(email):
        raise validation_error("email", "Format email tidak valid.")

    if email == email_sekarang:
        raise validation_error(
            "email", "Email baru tidak boleh sama dengan email saat ini."
        )

    existing = await db.scalar(
        select(User).where(func.lower(User.email) == email, User.id != user.id)
    )

    if existing is not None:
        raise validation_error("email", "Email sudah digunakan akun lain.")

    now = now_local()
    otp = await _latest_otp(db, user.id, OTP_PURPOSE_GANTI_EMAIL)

    if (
        otp is not None
        and otp.email_target == email
        and otp.last_sent_at is not None
    ):
        elapsed = (now - otp.last_sent_at).total_seconds()

        if elapsed < OTP_RESEND_SECONDS:
            remaining = int(OTP_RESEND_SECONDS - elapsed) + 1
            raise ApiError(
                429,
                f"Tunggu {remaining} detik sebelum meminta kode lagi.",
            )

    otp, code = await _store_otp(db, user, OTP_PURPOSE_GANTI_EMAIL, email)
    await db.commit()

    email_sent = True

    try:
        await send_otp_email(email, user.name, code, konteks="perubahan email")
    except Exception:  # noqa: BLE001 - permintaan tetap tersimpan
        email_sent = False

    await log_activity(
        db,
        aksi="permintaan_ganti_email",
        deskripsi=f"Permintaan ganti email {email_sekarang} -> {email}.",
        user_id=user.id,
        role=user.role,
        request=request,
        subject_type=USER_MODEL,
        subject_id=user.id,
        properties={
            "email_lama": email_sekarang,
            "email_baru": email,
            "email_sent": email_sent,
        },
    )

    return {
        "email": email,
        "otp_expires_in": OTP_TTL_SECONDS,
        "email_sent": email_sent,
        "message": (
            f"Kode OTP telah dikirim ke {email}."
            if email_sent
            else "Kode OTP gagal dikirim. Silakan minta kode ulang."
        ),
    }


@auth_register_router.post("/change-email/verify")
async def change_email_verify(
    payload: ChangeEmailVerifyIn,
    user: CurrentUser,
    db: DbSession,
    request: Request,
) -> dict:
    """Verifikasi kode OTP lalu perbarui email akun."""
    limiter.check(request, "change_email_verify", 10)

    email = _normalize_email(payload.email)
    code = payload.code.strip()

    if not CODE_PATTERN.match(code):
        raise validation_error("code", "Kode OTP harus 6 digit angka.")

    otp = await _latest_otp(db, user.id, OTP_PURPOSE_GANTI_EMAIL)
    now = now_local()

    if (
        otp is None
        or otp.expires_at <= now
        or _normalize_email(otp.email_target) != email
    ):
        raise validation_error(
            "code", "Kode OTP tidak valid atau sudah kedaluwarsa."
        )

    if otp.attempts >= OTP_MAX_ATTEMPTS:
        raise ApiError(
            429,
            "Terlalu banyak percobaan. Silakan minta kode OTP baru.",
        )

    if not _otp_matches(user.id, OTP_PURPOSE_GANTI_EMAIL, code, otp.code_hash):
        otp.attempts += 1
        otp.updated_at = now
        await db.commit()
        raise validation_error("code", "Kode OTP salah.")

    # Bisa saja email baru sudah dipakai akun lain sejak kode dikirim.
    existing = await db.scalar(
        select(User).where(func.lower(User.email) == email, User.id != user.id)
    )

    if existing is not None:
        otp.consumed_at = now
        otp.updated_at = now
        await db.commit()
        raise validation_error("email", "Email sudah digunakan akun lain.")

    email_lama = user.email
    otp.consumed_at = now
    otp.updated_at = now
    user.email = email
    user.email_verified_at = now
    user.updated_at = now
    await db.commit()

    await log_activity(
        db,
        aksi="ganti_email",
        deskripsi=f"Email akun diubah dari {email_lama} menjadi {email}.",
        user_id=user.id,
        role=user.role,
        request=request,
        subject_type=USER_MODEL,
        subject_id=user.id,
        properties={"email_lama": email_lama, "email_baru": email},
    )

    return {
        "message": "Email berhasil diperbarui.",
        "email": email,
        "user": serialize_user(user),
    }
