"""Penyimpanan berkas unggahan untuk materi, tugas, jawaban tugas, dan bank soal.

Berkas disimpan di `UPLOAD_DIR` (default `storage/uploads`) dengan nama acak
agar tidak bertabrakan. Ekstensi dan ukuran divalidasi sebelum ditulis.
"""

import uuid
from pathlib import Path
from typing import Annotated

from fastapi import APIRouter, Depends, UploadFile
from fastapi.responses import FileResponse
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from .config import settings
from .database import get_db
from .errors import forbidden, not_found, validation_error
from .models import (
    BankSoal,
    Guru,
    Kelas,
    Materi,
    OrangTua,
    PengumpulanTugas,
    Siswa,
    SiswaOrangTua,
    Tugas,
    User,
)
from .security import CurrentUser

ALLOWED_UPLOAD_EXTENSIONS = {
    ".pdf",
    ".doc",
    ".docx",
    ".xls",
    ".xlsx",
    ".ppt",
    ".pptx",
    ".txt",
    ".jpg",
    ".jpeg",
    ".png",
    ".webp",
    ".zip",
    ".rar",
}

MAX_UPLOAD_BYTES = 20 * 1024 * 1024


def _upload_root() -> Path:
    return Path(settings.upload_dir).resolve()


async def simpan_upload(
    file: UploadFile,
    kategori: str,
    allowed_extensions: set[str] | None = None,
) -> tuple[str, str]:
    """Simpan `UploadFile` dan kembalikan `(file_path, file_name)`.

    `file_path` memakai prefiks `/api/uploads/...` agar bisa dipetakan ke
    endpoint unduh/penyimpanan lain tanpa mengubah kontrak serializer.
    """
    original_name = Path(file.filename or "").name
    extension = Path(original_name).suffix.lower()
    diizinkan = allowed_extensions or ALLOWED_UPLOAD_EXTENSIONS

    if extension not in diizinkan:
        raise validation_error(
            "file",
            "Ekstensi file tidak diizinkan. Gunakan PDF, dokumen, gambar, atau arsip.",
        )

    content = await file.read(MAX_UPLOAD_BYTES + 1)

    if not content:
        raise validation_error("file", "File kosong tidak dapat diunggah.")

    if len(content) > MAX_UPLOAD_BYTES:
        raise validation_error("file", "Ukuran file maksimal 20 MB.")

    target_dir = _upload_root() / kategori
    target_dir.mkdir(parents=True, exist_ok=True)
    stored_name = f"{uuid.uuid4().hex}{extension}"
    (target_dir / stored_name).write_bytes(content)

    return f"/api/uploads/{kategori}/{stored_name}", original_name


# ---------------------------------------------------------------------------
# Unduh berkas
# ---------------------------------------------------------------------------

uploads_router = APIRouter(prefix="/uploads", tags=["uploads"])
DbSession = Annotated[AsyncSession, Depends(get_db)]

UPLOAD_KATEGORI = ("materi", "tugas", "jawaban", "bank-soal")


def _resolve_upload_path(kategori: str, filename: str) -> Path:
    """Petakan URL ke berkas di `UPLOAD_DIR` dengan proteksi path traversal."""
    if kategori not in UPLOAD_KATEGORI:
        raise not_found("Berkas")

    if not filename or filename != Path(filename).name or filename in (".", ".."):
        raise not_found("Berkas")

    root = _upload_root()
    target = (root / kategori / filename).resolve()

    if root != target.parent and root not in target.parents:
        raise not_found("Berkas")

    if not target.is_file():
        raise not_found("Berkas")

    return target


async def _find_upload_record(
    db: AsyncSession, kategori: str, file_path: str
) -> BankSoal | Materi | Tugas | PengumpulanTugas | None:
    if kategori == "materi":
        return await db.scalar(select(Materi).where(Materi.file_path == file_path))

    if kategori == "tugas":
        return await db.scalar(select(Tugas).where(Tugas.file_path == file_path))

    if kategori == "bank-soal":
        return await db.scalar(
            select(BankSoal).where(BankSoal.file_path == file_path)
        )

    return await db.scalar(
        select(PengumpulanTugas).where(PengumpulanTugas.file_jawaban == file_path)
    )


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


async def _authorize_download(
    db: AsyncSession,
    user: User,
    kategori: str,
    record: BankSoal | Materi | Tugas | PengumpulanTugas,
) -> None:
    """Pastikan pengguna berhak mengunduh berkas kategori tersebut."""
    if user.role in ("admin", "akademik"):
        return

    if user.role == "guru":
        guru = await db.scalar(
            select(Guru).where(Guru.user_id == user.id).limit(1)
        )

        if guru is None:
            raise forbidden()

        if kategori == "bank-soal":
            if record.guru_id != guru.id:
                raise forbidden()

            return

        if kategori in ("materi", "tugas"):
            if record.guru_id != guru.id:
                raise forbidden()

            return

        tugas = await db.get(Tugas, record.tugas_id)

        if tugas is None or tugas.guru_id != guru.id:
            raise forbidden()

        return

    if user.role == "siswa":
        siswa = await db.scalar(
            select(Siswa).where(Siswa.user_id == user.id).limit(1)
        )

        if siswa is None:
            raise forbidden()

        if kategori == "bank-soal":
            if siswa.kelas_id is None:
                raise forbidden()

            kelas = await db.get(Kelas, siswa.kelas_id)

            if kelas is None or kelas.tingkat != 12:
                raise forbidden()

            return

        if kategori in ("materi", "tugas"):
            if record.kelas_id != siswa.kelas_id:
                raise forbidden()

            return

        if record.siswa_id != siswa.id:
            raise forbidden()

        return

    if user.role == "orang_tua":
        orang_tua = await db.scalar(
            select(OrangTua).where(OrangTua.user_id == user.id).limit(1)
        )

        if orang_tua is None:
            raise forbidden()

        if kategori == "bank-soal":
            raise forbidden()

        anak = await _anak_tertaut(db, orang_tua.id)

        if not anak:
            raise forbidden()

        if kategori == "jawaban":
            if record.siswa_id not in anak:
                raise forbidden()

            return

        kelas_anak = (
            (
                await db.execute(
                    select(Siswa.kelas_id).where(Siswa.id.in_(anak))
                )
            )
            .scalars()
            .all()
        )

        if record.kelas_id not in set(kelas_anak):
            raise forbidden()

        return

    raise forbidden()


@uploads_router.get("/{kategori}/{filename}")
async def download_upload(
    kategori: str,
    filename: str,
    db: DbSession,
    user: CurrentUser,
) -> FileResponse:
    """Unduh lampiran materi/tugas/jawaban/bank soal sesuai hak akses role."""
    file_path = f"/api/uploads/{kategori}/{filename}"
    target = _resolve_upload_path(kategori, filename)
    record = await _find_upload_record(db, kategori, file_path)

    if record is None:
        raise not_found("Berkas")

    await _authorize_download(db, user, kategori, record)

    return FileResponse(
        target,
        filename=record.file_name or filename,
        media_type="application/octet-stream",
        headers={"X-Content-Type-Options": "nosniff"},
    )
