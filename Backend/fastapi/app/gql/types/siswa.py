"""Tipe GraphQL untuk model SQLAlchemy Siswa.

Membedakan ringkasan siswa (id, nis, nama), profil siswa milik pengguna yang
login, dan profil lengkap yang hanya boleh diakses pihak berwenang.
"""

import strawberry

from .jadwal import JadwalType
from .kelas import KelasType
from .orang_tua import OrangTuaType


@strawberry.type(name="SiswaProfil")
class SiswaProfilType:
    """Profil ringkas siswa pada query `me`."""

    siswa_id: int
    nis: str
    nama: str
    kelas: KelasType | None


@strawberry.type(name="SiswaRingkas")
class SiswaRingkasType:
    """Data siswa minimal untuk daftar per kelas."""

    id: int
    nis: str
    nama: str


@strawberry.type(name="ProfilSiswa")
class ProfilSiswaType:
    """Profil siswa lengkap dengan kelas, jadwal, dan orang tua.

    `alamat` dan `nomor_telepon` hanya diisi ketika peminta adalah siswa itu
    sendiri; peminta lain menerima `null`.
    """

    siswa_id: int
    nis: str
    nama: str
    kelas: KelasType | None
    jadwal: list[JadwalType]
    orang_tua: list[OrangTuaType]
    alamat: str | None
    nomor_telepon: str | None
