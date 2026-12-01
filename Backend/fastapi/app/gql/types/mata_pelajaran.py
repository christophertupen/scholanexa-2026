"""Tipe GraphQL untuk model SQLAlchemy MataPelajaran.

Memetakan kode dan nama mata pelajaran tanpa membuka detail internal.
"""

from typing import Any

import strawberry


@strawberry.type(name="MataPelajaran")
class MataPelajaranType:
    """Mata pelajaran yang diajar pada suatu jadwal."""

    id: int
    kode_mapel: str
    nama_mapel: str

    @classmethod
    def from_model(cls, row: Any) -> "MataPelajaranType":
        return cls(
            id=row.id,
            kode_mapel=row.kode_mapel,
            nama_mapel=row.nama_mapel,
        )
