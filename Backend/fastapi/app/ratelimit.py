import time
from collections import defaultdict

from fastapi import Request

from .errors import ApiError


class RateLimiter:
    """Pembatas laju sederhana per IP untuk satu proses uvicorn.

    Cukup untuk kebutuhan API mobile; bila nanti dijalankan multi-worker,
    ganti dengan penyimpanan bersama (Redis) tanpa mengubah pemanggilnya.
    """

    def __init__(self) -> None:
        self._hits: dict[tuple[str, str], list[float]] = defaultdict(list)

    def reset(self) -> None:
        self._hits.clear()

    def check(self, request: Request, bucket: str, limit: int, window: int = 60) -> None:
        client = request.client.host if request.client else "unknown"
        key = (bucket, client)
        now = time.monotonic()
        cutoff = now - window

        recent = [stamp for stamp in self._hits[key] if stamp > cutoff]
        self._hits[key] = recent

        if len(recent) >= limit:
            retry_after = max(1, int(window - (now - recent[0])) + 1)
            raise ApiError(
                429,
                f"Terlalu banyak permintaan. Coba lagi dalam {retry_after} detik.",
            )

        recent.append(now)


limiter = RateLimiter()
