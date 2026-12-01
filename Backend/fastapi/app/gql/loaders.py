"""DataLoader per-request untuk relasi GraphQL.

Setiap request GraphQL memiliki satu set loader yang mengelompokkan permintaan
relasi (kelas, guru, mata pelajaran, orang tua) menjadi satu kueri SQL per
batch sehingga tidak terjadi N+1.
"""

from collections.abc import Sequence
from dataclasses import dataclass
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from strawberry.dataloader import DataLoader

from ..models import (
    Guru,
    GuruMataPelajaran,
    Kelas,
    MataPelajaran,
    OrangTua,
    SiswaOrangTua,
)


@dataclass
class Loaders:
    """Kumpulan DataLoader yang dipakai resolver GraphQL."""

    kelas: DataLoader[Any, Any]
    guru: DataLoader[Any, Any]
    mata_pelajaran: DataLoader[Any, Any]
    orang_tua_by_siswa: DataLoader[Any, Any]
    mata_pelajaran_by_guru: DataLoader[Any, Any]


def build_loaders(db: AsyncSession) -> Loaders:
    """Bangun DataLoader baru yang terikat pada satu sesi database."""

    async def load_kelas(ids: Sequence[int]) -> list[Kelas | None]:
        rows = (
            (await db.execute(select(Kelas).where(Kelas.id.in_(list(ids)))))
            .scalars()
            .all()
        )
        by_id = {row.id: row for row in rows}
        return [by_id.get(key) for key in ids]

    async def load_guru(ids: Sequence[int]) -> list[Guru | None]:
        rows = (
            (await db.execute(select(Guru).where(Guru.id.in_(list(ids)))))
            .scalars()
            .all()
        )
        by_id = {row.id: row for row in rows}
        return [by_id.get(key) for key in ids]

    async def load_mata_pelajaran(
        ids: Sequence[int],
    ) -> list[MataPelajaran | None]:
        rows = (
            (
                await db.execute(
                    select(MataPelajaran).where(MataPelajaran.id.in_(list(ids)))
                )
            )
            .scalars()
            .all()
        )
        by_id = {row.id: row for row in rows}
        return [by_id.get(key) for key in ids]

    async def load_orang_tua_by_siswa(
        siswa_ids: Sequence[int],
    ) -> list[list[OrangTua]]:
        rows = (
            await db.execute(
                select(SiswaOrangTua.siswa_id, OrangTua)
                .join(OrangTua, OrangTua.id == SiswaOrangTua.orang_tua_id)
                .where(
                    SiswaOrangTua.siswa_id.in_(list(siswa_ids)),
                    SiswaOrangTua.status == "active",
                )
                .order_by(SiswaOrangTua.siswa_id, OrangTua.id)
            )
        ).all()
        grouped: dict[int, list[OrangTua]] = {key: [] for key in siswa_ids}
        for siswa_id, orang_tua in rows:
            grouped[siswa_id].append(orang_tua)
        return [grouped[key] for key in siswa_ids]

    async def load_mata_pelajaran_by_guru(
        guru_ids: Sequence[int],
    ) -> list[list[MataPelajaran]]:
        rows = (
            await db.execute(
                select(GuruMataPelajaran.guru_id, MataPelajaran)
                .join(
                    MataPelajaran,
                    MataPelajaran.id == GuruMataPelajaran.mata_pelajaran_id,
                )
                .where(GuruMataPelajaran.guru_id.in_(list(guru_ids)))
                .order_by(GuruMataPelajaran.guru_id, MataPelajaran.id)
            )
        ).all()
        grouped: dict[int, list[MataPelajaran]] = {key: [] for key in guru_ids}
        for guru_id, mata_pelajaran in rows:
            grouped[guru_id].append(mata_pelajaran)
        return [grouped[key] for key in guru_ids]

    return Loaders(
        kelas=DataLoader(load_fn=load_kelas),
        guru=DataLoader(load_fn=load_guru),
        mata_pelajaran=DataLoader(load_fn=load_mata_pelajaran),
        orang_tua_by_siswa=DataLoader(load_fn=load_orang_tua_by_siswa),
        mata_pelajaran_by_guru=DataLoader(load_fn=load_mata_pelajaran_by_guru),
    )
