from dataclasses import dataclass

import httpx

from .config import settings
from .errors import ApiError

GOOGLE_TOKENINFO_URL = "https://oauth2.googleapis.com/tokeninfo"


@dataclass(frozen=True)
class GoogleIdentity:
    """Identitas Google yang sudah lolos verifikasi token."""

    email: str
    name: str | None = None
    avatar_url: str | None = None


async def verify_google_id_token(id_token: str) -> GoogleIdentity:
    """Verifikasi ID token Google lewat endpoint tokeninfo resmi.

    `aud` token wajib cocok dengan salah satu client ID pada
    `GOOGLE_CLIENT_IDS`. Bila belum dikonfigurasi, login Google dinonaktifkan.
    """
    client_ids = settings.google_client_id_list

    if not client_ids:
        raise ApiError(503, "Login Google belum dikonfigurasi pada server.")

    try:
        async with httpx.AsyncClient(timeout=10) as client:
            response = await client.get(
                GOOGLE_TOKENINFO_URL, params={"id_token": id_token}
            )
    except httpx.HTTPError:
        raise ApiError(
            503, "Tidak dapat memverifikasi token Google. Silakan coba lagi."
        ) from None

    if response.status_code != 200:
        raise ApiError(401, "Token Google tidak valid atau sudah kedaluwarsa.")

    try:
        payload = response.json()
    except ValueError:
        raise ApiError(401, "Token Google tidak valid.") from None

    audience = payload.get("aud")

    if audience not in client_ids:
        raise ApiError(401, "Token Google bukan untuk aplikasi ScholaNexa.")

    email = str(payload.get("email") or "").strip().lower()

    if not email:
        raise ApiError(401, "Akun Google tidak memiliki email.")

    if payload.get("email_verified") not in (True, "true"):
        raise ApiError(401, "Email Google belum terverifikasi.")

    return GoogleIdentity(
        email=email,
        name=(str(payload.get("name") or "").strip() or None),
        avatar_url=(str(payload.get("picture") or "").strip() or None),
    )
