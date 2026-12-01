"""Permission class GraphQL untuk autentikasi dan otorisasi berbasis role."""

from typing import Any, ClassVar

from strawberry.exceptions import StrawberryGraphQLError
from strawberry.permission import BasePermission
from strawberry.types import Info

from .context import GqlContext

ALLOWED_GRAPHQL_ROLES: tuple[str, ...] = ("guru", "siswa", "orang_tua")


class IsAuthenticated(BasePermission):
    """Tolak request tanpa token/sesi valid (`UNAUTHENTICATED`) atau akun nonaktif (`FORBIDDEN`)."""

    message = "Unauthenticated."
    error_extensions = {"code": "UNAUTHENTICATED"}

    def has_permission(
        self, source: Any, info: Info[GqlContext, Any], **kwargs: Any
    ) -> bool:
        ctx = info.context
        if ctx.auth is not None:
            return True

        if ctx.auth_error is not None and ctx.auth_error.status_code == 403:
            raise StrawberryGraphQLError(
                ctx.auth_error.message,
                extensions={"code": "FORBIDDEN"},
            )

        return False


class HasRole(BasePermission):
    """Izinkan hanya role mobile (`guru`, `siswa`, `orang_tua`); role lain ditolak `FORBIDDEN`."""

    allowed_roles: ClassVar[tuple[str, ...]] = ALLOWED_GRAPHQL_ROLES
    message = "This action is unauthorized."
    error_extensions = {"code": "FORBIDDEN"}

    def has_permission(
        self, source: Any, info: Info[GqlContext, Any], **kwargs: Any
    ) -> bool:
        auth = info.context.auth
        if auth is None:
            return False

        return auth.user.role in self.allowed_roles

    @classmethod
    def for_roles(cls, *roles: str) -> type["HasRole"]:
        """Buat subclass HasRole khusus untuk subset role tertentu."""
        suffix = "_".join(roles) or "none"
        return type(
            f"HasRole_{suffix}",
            (cls,),
            {"allowed_roles": roles},
        )
