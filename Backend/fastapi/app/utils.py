from datetime import date, datetime, time, timezone
from decimal import Decimal
from zoneinfo import ZoneInfo

APP_TZ = ZoneInfo("Asia/Jakarta")


def now_local() -> datetime:
    """Waktu lokal tanpa timezone, sama seperti nilai yang ditulis Laravel."""
    return datetime.now(APP_TZ).replace(tzinfo=None)


def to_local_naive(value: datetime | None) -> datetime | None:
    """Normalkan datetime ber-timezone ke waktu lokal naive (Asia/Jakarta)."""
    if value is None:
        return None

    if value.tzinfo is None:
        return value

    return value.astimezone(APP_TZ).replace(tzinfo=None)


def iso_datetime(value: datetime | None) -> str | None:
    if value is None:
        return None

    if value.tzinfo is None:
        value = value.replace(tzinfo=APP_TZ)

    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")


def iso_date(value: date | None) -> str | None:
    if value is None:
        return None

    return value.isoformat()


def iso_time(value: time | None) -> str | None:
    if value is None:
        return None

    return value.strftime("%H:%M:%S")


def decimal_string(value: Decimal | None, places: int = 2) -> str | None:
    if value is None:
        return None

    return f"{Decimal(value):.{places}f}"
