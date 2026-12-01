"""Konteks GraphQL berisi sesi database dan pengguna saat ini.
Pengecekan token wajib memakai ulang alur di app/security.py: JWT, sesi `jti`,
status `is_active`, dan role yang dibaca dari database. Tidak ada jalur autentikasi
GraphQL tersendiri.
"""

from typing import Annotated

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession
from strawberry.fastapi import BaseContext

from ..database import get_db
from ..errors import ApiError, unauthenticated
from ..models import User
from ..security import AuthContext, authenticate_token, bearer_scheme
from .loaders import Loaders, build_loaders


class GqlContext(BaseContext):
    """Konteks per-request GraphQL yang menyimpan sesi DB dan hasil autentikasi."""

    def __init__(
        self,
        db: AsyncSession,
        auth: AuthContext | None = None,
        auth_error: ApiError | None = None,
        loaders: Loaders | None = None,
    ) -> None:
        super().__init__()
        self.db = db
        self.auth = auth
        self.auth_error = auth_error
        self.loaders = loaders if loaders is not None else build_loaders(db)

    @property
    def user(self) -> User | None:
        return self.auth.user if self.auth is not None else None


async def get_context(
    db: Annotated[AsyncSession, Depends(get_db)],
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
) -> GqlContext:
    """Bangun GqlContext memakai validasi token satu jalur dengan REST."""
    auth: AuthContext | None = None
    auth_error: ApiError | None = None

    if credentials is None or credentials.scheme.lower() != "bearer":
        auth_error = unauthenticated()
    else:
        try:
            auth = await authenticate_token(credentials.credentials, db)
        except ApiError as exc:
            auth_error = exc

    return GqlContext(db=db, auth=auth, auth_error=auth_error)
