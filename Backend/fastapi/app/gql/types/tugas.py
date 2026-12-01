"""Tipe GraphQL untuk tugas dan pengumpulan tugas."""

from datetime import datetime
from typing import Any

import strawberry


@strawberry.type(name="Tugas")
class TugasType:
    """Satu tugas yang dibuat guru untuk kelas dan mata pelajaran tertentu."""

    id: int
    guru_id: int
    mata_pelajaran_id: int
    kelas_id: int
    judul: str
    deskripsi: str | None
    file_path: str | None
    file_name: str | None
    deadline: datetime
    created_at: datetime | None
    updated_at: datetime | None

    @classmethod
    def from_model(cls, row: Any) -> "TugasType":
        return cls(
            id=row.id,
            guru_id=row.guru_id,
            mata_pelajaran_id=row.mata_pelajaran_id,
            kelas_id=row.kelas_id,
            judul=row.judul,
            deskripsi=row.deskripsi,
            file_path=row.file_path,
            file_name=row.file_name,
            deadline=row.deadline,
            created_at=row.created_at,
            updated_at=row.updated_at,
        )


@strawberry.type(name="PengumpulanTugas")
class PengumpulanTugasType:
    """Jawaban tugas milik siswa beserta nilai dari guru."""

    id: int
    tugas_id: int
    siswa_id: int
    file_jawaban: str
    file_name: str | None
    waktu_kumpul: datetime
    status: str
    nilai: float | None
    catatan_guru: str | None
    dinilai_oleh: int | None
    dinilai_at: datetime | None
    created_at: datetime | None
    updated_at: datetime | None

    @classmethod
    def from_model(cls, row: Any) -> "PengumpulanTugasType":
        return cls(
            id=row.id,
            tugas_id=row.tugas_id,
            siswa_id=row.siswa_id,
            file_jawaban=row.file_jawaban,
            file_name=row.file_name,
            waktu_kumpul=row.waktu_kumpul,
            status=row.status,
            nilai=float(row.nilai) if row.nilai is not None else None,
            catatan_guru=row.catatan_guru,
            dinilai_oleh=row.dinilai_oleh,
            dinilai_at=row.dinilai_at,
            created_at=row.created_at,
            updated_at=row.updated_at,
        )


@strawberry.type(name="HapusTugas")
class HapusTugasType:
    """Hasil penghapusan tugas."""

    id: int
    dihapus: bool
