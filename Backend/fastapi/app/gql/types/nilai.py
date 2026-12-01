"""Tipe GraphQL untuk nilai semester dan riwayatnya."""

from datetime import datetime
from typing import Any

import strawberry
from strawberry.scalars import JSON


@strawberry.type(name="NilaiSemester")
class NilaiSemesterType:
    """Satu baris nilai semester yang disimpan lewat mutation."""

    id: int
    siswa_id: int
    mata_pelajaran_id: int
    guru_id: int
    kelas_id: int
    tahun_ajaran_id: int
    semester: str
    nilai: float
    catatan_guru: str | None
    status_lulus: str | None
    created_at: datetime | None
    updated_at: datetime | None

    @classmethod
    def from_model(cls, row: Any) -> "NilaiSemesterType":
        return cls(
            id=row.id,
            siswa_id=row.siswa_id,
            mata_pelajaran_id=row.mata_pelajaran_id,
            guru_id=row.guru_id,
            kelas_id=row.kelas_id,
            tahun_ajaran_id=row.tahun_ajaran_id,
            semester=row.semester,
            nilai=float(row.nilai),
            catatan_guru=row.catatan_guru,
            status_lulus=row.status_lulus,
            created_at=row.created_at,
            updated_at=row.updated_at,
        )


@strawberry.type(name="NilaiSemesterRiwayat")
class NilaiSemesterRiwayatType:
    """Jejak perubahan nilai semester (dibuat/diubah)."""

    id: int
    nilai_semester_id: int
    diubah_oleh: int
    aksi: str
    perubahan: JSON | None
    created_at: datetime | None

    @classmethod
    def from_model(cls, row: Any) -> "NilaiSemesterRiwayatType":
        return cls(
            id=row.id,
            nilai_semester_id=row.nilai_semester_id,
            diubah_oleh=row.diubah_oleh,
            aksi=row.aksi,
            perubahan=row.perubahan,
            created_at=row.created_at,
        )
