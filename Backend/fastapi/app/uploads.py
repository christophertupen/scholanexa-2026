"""Penyimpanan berkas unggahan untuk materi, tugas, dan jawaban tugas.

Berkas disimpan di `UPLOAD_DIR` (default `storage/uploads`) dengan nama acak
agar tidak bertabrakan. Ekstensi dan ukuran divalidasi sebelum ditulis.
"""

import uuid
from pathlib import Path

from fastapi import UploadFile

from .config import settings
from .errors import validation_error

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


async def simpan_upload(file: UploadFile, kategori: str) -> tuple[str, str]:
    """Simpan `UploadFile` dan kembalikan `(file_path, file_name)`.

    `file_path` memakai prefiks `/api/uploads/...` agar bisa dipetakan ke
    endpoint unduh/penyimpanan lain tanpa mengubah kontrak serializer.
    """
    original_name = Path(file.filename or "").name
    extension = Path(original_name).suffix.lower()

    if extension not in ALLOWED_UPLOAD_EXTENSIONS:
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
