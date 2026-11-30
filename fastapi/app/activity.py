from datetime import datetime
from typing import Any

from fastapi import Request
from sqlalchemy.ext.asyncio import AsyncSession

from .models import Activity
from .utils import now_local

USER_MODEL = "App\\Models\\User"


async def log_activity(
    db: AsyncSession,
    *,
    aksi: str,
    deskripsi: str,
    user_id: int | None = None,
    role: str | None = None,
    request: Request | None = None,
    subject_type: str | None = None,
    subject_id: int | None = None,
    properties: dict[str, Any] | None = None,
) -> None:
    """Tulis log ke tabel `activity_log` (tabel yang dibaca widget Filament).

    Kegagalan mencatat log tidak boleh menggagalkan request pengguna.
    """
    try:
        payload = dict(properties or {})
        payload.setdefault("aksi", aksi)

        if role is not None:
            payload.setdefault("role", role)

        if request is not None:
            payload.setdefault("ip_address", request.client.host if request.client else None)
            payload.setdefault("user_agent", request.headers.get("user-agent"))

        stamp = now_local()
        db.add(
            Activity(
                log_name="auth",
                description=deskripsi,
                subject_type=subject_type,
                subject_id=subject_id,
                causer_type=USER_MODEL if user_id is not None else None,
                causer_id=user_id,
                properties=payload,
                event=aksi,
                created_at=stamp,
                updated_at=stamp,
            )
        )
        await db.commit()
    except Exception:  # noqa: BLE001 - logging tidak boleh memutus alur utama
        await db.rollback()
