"""Tipe GraphQL untuk model SQLAlchemy User (profil ringkas pengguna).

Selain identitas dasar, tipe ini membawa profil tambahan sesuai role:
`siswa`, `guru`, atau `orang_tua`.
"""

import strawberry

from .guru import GuruProfilType
from .orang_tua import OrangTuaProfilType
from .siswa import SiswaProfilType


@strawberry.type(name="User")
class UserType:
    """Representasi pengguna terautentikasi pada query `me`."""

    id: int
    name: str
    email: str
    role: str
    siswa: SiswaProfilType | None = None
    guru: GuruProfilType | None = None
    orang_tua: OrangTuaProfilType | None = None
