"""Tipe GraphQL untuk model SQLAlchemy Kelas.

Memetakan identitas kelas (nama dan tingkat) yang dipakai jadwal maupun
profil siswa.
"""

from typing import Any

import strawberry


@strawberry.type(name="Kelas")
class KelasType:
    """Kelas sekolah yang dipakai pada jadwal dan profil."""

    id: int
    nama_kelas: str
    tingkat: int

    @classmethod
    def from_model(cls, row: Any) -> "KelasType":
        return cls(id=row.id, nama_kelas=row.nama_kelas, tingkat=row.tingkat)
