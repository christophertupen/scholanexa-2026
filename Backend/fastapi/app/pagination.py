from math import ceil
from urllib.parse import urlencode

from fastapi import Request
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.sql import Select


def _base_url(request: Request) -> str:
    scheme = request.headers.get("x-forwarded-proto", request.url.scheme)
    host = request.headers.get("host", request.url.netloc)
    return f"{scheme}://{host}{request.url.path}"


async def paginate(
    db: AsyncSession,
    stmt: Select,
    request: Request,
    per_page: int,
    serializer,
) -> dict:
    count_stmt = select(func.count()).select_from(stmt.order_by(None).subquery())
    total = int(await db.scalar(count_stmt) or 0)

    try:
        page = max(int(request.query_params.get("page", 1)), 1)
    except (TypeError, ValueError):
        page = 1

    rows = (
        (
            await db.execute(
                stmt.limit(per_page).offset((page - 1) * per_page)
            )
        )
        .scalars()
        .unique()
        .all()
    )

    last_page = max(ceil(total / per_page), 1)
    base = _base_url(request)
    params = {
        key: value
        for key, value in request.query_params.multi_items()
        if key != "page"
    }

    def page_url(target: int | None) -> str | None:
        if target is None:
            return None

        query = {**params, "page": target}

        return f"{base}?{urlencode(query)}"

    links = []

    if page > 1:
        links.append(
            {"url": page_url(page - 1), "label": "&laquo; Previous", "active": False}
        )

    for number in range(1, last_page + 1):
        links.append(
            {"url": page_url(number), "label": str(number), "active": number == page}
        )

    if page < last_page:
        links.append({"url": page_url(page + 1), "label": "Next &raquo;", "active": False})

    first_item = (page - 1) * per_page + 1 if total > 0 else None
    last_item = min(page * per_page, total) if total > 0 else None

    return {
        "current_page": page,
        "data": [serializer(row) for row in rows],
        "first_page_url": page_url(1),
        "from": first_item,
        "last_page": last_page,
        "last_page_url": page_url(last_page),
        "links": links,
        "next_page_url": page_url(page + 1) if page < last_page else None,
        "path": base,
        "per_page": per_page,
        "prev_page_url": page_url(page - 1) if page > 1 else None,
        "to": last_item,
        "total": total,
    }
