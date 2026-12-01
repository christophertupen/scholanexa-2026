import uuid
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from typing import Annotated, Callable

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerifyMismatchError
from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from .config import settings
from .database import get_db
from .errors import ApiError, forbidden, unauthenticated
from .models import ApiSession, User
from .serializers import serialize_user
from .utils import APP_TZ, now_local

password_hasher = PasswordHasher()
bearer_scheme = HTTPBearer(auto_error=False)

# Hash dummy agar waktu respons login untuk email tidak terdaftar seragam
# dengan email terdaftar (mencegah enumerasi akun lewat timing).
DUMMY_PASSWORD_HASH = password_hasher.hash("scholanexa-dummy-password")


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return password_hasher.verify(password_hash, password)
    except (VerifyMismatchError, InvalidHashError):
        return False


@dataclass(frozen=True)
class IssuedToken:
    token: str
    jti: str
    expires_at: datetime


@dataclass(frozen=True)
class AuthContext:
    user: User
    session: ApiSession


def _to_utc(value: datetime) -> datetime:
    """Naive datetime lokal (Asia/Jakarta) -> aware UTC untuk klaim JWT."""
    return value.replace(tzinfo=APP_TZ).astimezone(timezone.utc)


def issue_access_token(user: User) -> IssuedToken:
    now = now_local()
    expires_at = now + timedelta(minutes=settings.jwt_expire_minutes)
    jti = uuid.uuid4().hex

    payload = {
        "sub": str(user.id),
        "email": user.email,
        "role": user.role,
        "jti": jti,
        "exp": _to_utc(expires_at),
        "iat": _to_utc(now),
    }

    token = jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)

    return IssuedToken(token=token, jti=jti, expires_at=expires_at)


def decode_access_token(token: str) -> dict:
    try:
        return jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
        )
    except jwt.PyJWTError:
        raise unauthenticated() from None


async def create_api_session(
    db: AsyncSession, user: User, issued: IssuedToken, device_name: str | None = None
) -> ApiSession:
    session = ApiSession(
        user_id=user.id,
        jti=issued.jti,
        device_name=device_name,
        expires_at=issued.expires_at,
        created_at=now_local(),
    )
    db.add(session)

    return session


async def build_login_response(
    db: AsyncSession, user: User, request: Request
) -> dict:
    issued = issue_access_token(user)
    await create_api_session(
        db, user, issued, device_name=request.headers.get("x-device-name")
    )
    await db.commit()

    return {
        "access_token": issued.token,
        "token_type": "bearer",
        "expires_in": 60 * settings.jwt_expire_minutes,
        "user": serialize_user(user),
    }


async def authenticate_token(token: str, db: AsyncSession) -> AuthContext:
    """Validasi JWT, sesi `api_sessions` (`jti`), keberadaan user, dan status aktif."""
    payload = decode_access_token(token)

    jti = payload.get("jti")

    if not jti:
        raise unauthenticated()

    subject = payload.get("sub")

    try:
        user_id = int(subject)
    except (TypeError, ValueError):
        raise unauthenticated() from None

    session = await db.scalar(select(ApiSession).where(ApiSession.jti == jti))
    now = now_local()

    if (
        session is None
        or session.user_id != user_id
        or session.revoked_at is not None
        or session.expires_at <= now
    ):
        raise unauthenticated()

    # Role dan status akun selalu dibaca dari database, bukan dari klaim token,
    # agar perubahan role/penonaktifan akun langsung berlaku tanpa login ulang.
    user = await db.get(User, user_id)

    if user is None:
        raise unauthenticated()

    if not user.is_active:
        raise ApiError(403, "Akun tidak aktif.")

    return AuthContext(user=user, session=session)


async def get_auth_context(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
    db: Annotated[AsyncSession, Depends(get_db)],
) -> AuthContext:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise unauthenticated()

    return await authenticate_token(credentials.credentials, db)


async def get_current_user(auth: Annotated[AuthContext, Depends(get_auth_context)]) -> User:
    return auth.user


CurrentAuth = Annotated[AuthContext, Depends(get_auth_context)]
CurrentUser = Annotated[User, Depends(get_current_user)]


def require_roles(*roles: str) -> Callable:
    async def dependency(user: CurrentUser) -> User:
        if user.role not in roles:
            raise forbidden()

        return user

    return dependency


AcademicRoles = Annotated[User, Depends(require_roles("admin", "akademik", "guru"))]
FinanceRoles = Annotated[User, Depends(require_roles("admin", "akademik"))]
