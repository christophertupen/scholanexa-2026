"""Pembentuk error GraphQL yang seragam.

Semua kegagalan yang diharapkan memakai `extensions.code` baku
(`UNAUTHENTICATED`, `FORBIDDEN`, `BAD_USER_INPUT`) tanpa membocorkan detail
internal atau stack trace.
"""

from strawberry.exceptions import StrawberryGraphQLError


def forbidden(message: str = "This action is unauthorized.") -> None:
    """Lempar error FORBIDDEN."""
    raise StrawberryGraphQLError(message, extensions={"code": "FORBIDDEN"})


def bad_user_input(message: str) -> None:
    """Lempar error BAD_USER_INPUT untuk argumen yang tidak valid."""
    raise StrawberryGraphQLError(message, extensions={"code": "BAD_USER_INPUT"})


def not_found(what: str = "Data") -> None:
    """Lempar error NOT_FOUND untuk record yang diminta tetapi tidak ada."""
    raise StrawberryGraphQLError(
        f"{what} tidak ditemukan.",
        extensions={"code": "NOT_FOUND"},
    )
