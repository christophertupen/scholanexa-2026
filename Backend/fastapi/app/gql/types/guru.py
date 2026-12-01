"""Tipe GraphQL untuk model SQLAlchemy Guru.

Menyediakan identitas guru ringkas untuk relasi jadwal, profil guru yang
sedang login, serta daftar kelas dan mata pelajaran yang diampu.
"""

from typing import Any

import strawberry

from .kelas import KelasType
from .mata_pelajaran import MataPelajaranType


@strawberry.type(name="Guru")
class GuruType:
    """Identitas guru ringkas yang aman ditampilkan pada jadwal."""

    id: int
    nip: str
    nama: str

    @classmethod
    def from_model(cls, row: Any) -> "GuruType":
        return cls(id=row.id, nip=row.nip, nama=row.nama)


@strawberry.type(name="GuruProfil")
class GuruProfilType:
    """Profil guru milik pengguna yang sedang login."""

    guru_id: int
    nip: str
    nama: str
    nomor_telepon: str | None


@strawberry.type(name="GuruSaya")
class GuruSayaType:
    """Profil guru beserta mata pelajaran yang diampu."""

    guru_id: int
    nip: str
    nama: str
    nomor_telepon: str | None
    mata_pelajaran: list[MataPelajaranType]


@strawberry.type(name="KelasDiampu")
class KelasDiampuType:
    """Kelas yang diajar guru beserta mata pelajaran di kelas tersebut."""

    kelas: KelasType
    mata_pelajaran: list[MataPelajaranType]
