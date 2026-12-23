"""Integrasi Midtrans Snap dan verifikasi notifikasi pembayaran.

Modul ini sengaja dipisah dari `api.py` agar mudah di-mock pada test dan agar
seluruh akses jaringan ke Midtrans terkonsentrasi di satu tempat.
"""

import base64
import hashlib
import hmac
from typing import Any

import httpx

from .config import settings
from .errors import ApiError

MIDTRANS_BELUM_DIKONFIGURASI = (
    "Pembayaran online belum dikonfigurasi. Hubungi admin sekolah."
)


def signature_key(
    order_id: str, status_code: str, gross_amount: str
) -> str:
    """Hitung signature notifikasi Midtrans (SHA512)."""
    raw = f"{order_id}{status_code}{gross_amount}{settings.midtrans_server_key}"

    return hashlib.sha512(raw.encode()).hexdigest()


def verifikasi_signature(payload: dict[str, Any]) -> bool:
    """Cocokkan `signature_key` notifikasi dengan server key aplikasi."""
    if not settings.midtrans_enabled:
        return False

    received = str(payload.get("signature_key") or "")

    if not received:
        return False

    expected = signature_key(
        str(payload.get("order_id") or ""),
        str(payload.get("status_code") or ""),
        str(payload.get("gross_amount") or ""),
    )

    return hmac.compare_digest(expected, received)


async def buat_transaksi_snap(
    *,
    order_id: str,
    gross_amount: int,
    item_details: list[dict[str, Any]],
    customer_details: dict[str, Any],
) -> dict[str, Any]:
    """Buat transaksi Snap lalu kembalikan respons Midtrans (token + URL)."""
    if not settings.midtrans_enabled:
        raise ApiError(503, MIDTRANS_BELUM_DIKONFIGURASI)

    credentials = base64.b64encode(
        f"{settings.midtrans_server_key}:".encode()
    ).decode()

    payload = {
        "transaction_details": {
            "order_id": order_id,
            "gross_amount": gross_amount,
        },
        "item_details": item_details,
        "customer_details": customer_details,
        "callbacks": {
            "finish": settings.midtrans_finish_redirect_url,
        },
    }

    try:
        async with httpx.AsyncClient(timeout=25) as client:
            response = await client.post(
                f"{settings.midtrans_snap_base_url}/snap/v1/transactions",
                json=payload,
                headers={
                    "Authorization": f"Basic {credentials}",
                    "Accept": "application/json",
                    "Content-Type": "application/json",
                },
            )
    except httpx.HTTPError as error:
        raise ApiError(
            502, "Pembayaran online sedang tidak dapat dihubungi. Coba lagi."
        ) from error

    if response.status_code >= 400:
        raise ApiError(
            502,
            "Pembayaran online gagal dibuat. Periksa data tagihan lalu coba lagi.",
        )

    data = response.json()

    if not data.get("redirect_url"):
        raise ApiError(
            502, "Midtrans tidak mengembalikan halaman pembayaran."
        )

    return data
