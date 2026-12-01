"""Tipe GraphQL untuk model SQLAlchemy Jadwal.

Relasi kelas, guru, dan mata pelajaran dimuat lewat DataLoader pada resolver
masing-masing agar tidak menimbulkan N+1.
"""

from typing import Any

import strawberry
from strawberry.types import Info

from .guru import GuruType
from .kelas import KelasType
from .mata_pelajaran import MataPelajaranType


@strawberry.type(name="Jadwal")
class JadwalType:
    """Satu baris jadwal pelajaran."""

    row: strawberry.Private[Any]

    @strawberry.field
    def id(self) -> int:
        return self.row.id

    @strawberry.field
    def hari(self) -> str:
        return self.row.hari

    @strawberry.field
    def jam_mulai(self) -> str:
        return self.row.jam_mulai.strftime("%H:%M:%S")

    @strawberry.field
    def jam_selesai(self) -> str:
        return self.row.jam_selesai.strftime("%H:%M:%S")

    @strawberry.field
    def ruang(self) -> str | None:
        return self.row.ruang

    @strawberry.field
    async def kelas(self, info: Info[Any, Any]) -> KelasType:
        row = await info.context.loaders.kelas.load(self.row.kelas_id)
        assert row is not None
        return KelasType.from_model(row)

    @strawberry.field
    async def guru(self, info: Info[Any, Any]) -> GuruType:
        row = await info.context.loaders.guru.load(self.row.guru_id)
        assert row is not None
        return GuruType.from_model(row)

    @strawberry.field
    async def mata_pelajaran(self, info: Info[Any, Any]) -> MataPelajaranType:
        row = await info.context.loaders.mata_pelajaran.load(
            self.row.mata_pelajaran_id
        )
        assert row is not None
        return MataPelajaranType.from_model(row)

    @classmethod
    def from_model(cls, row: Any) -> "JadwalType":
        return cls(row=row)
