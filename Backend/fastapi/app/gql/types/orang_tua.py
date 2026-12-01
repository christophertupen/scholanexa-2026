"""Tipe GraphQL untuk relasi orang tua dan anak.

Hanya relasi berstatus `active` yang ditampilkan. Dipakai oleh query `me`
(profil orang tua) dan `profilSiswa`.
"""

import strawberry

from .kelas import KelasType


@strawberry.type(name="OrangTua")
class OrangTuaType:
    """Data orang tua yang tertaut pada seorang siswa."""

    id: int
    nama: str
    nomor_telepon: str | None


@strawberry.type(name="Anak")
class AnakType:
    """Ringkasan anak yang tertaut ke akun orang tua."""

    siswa_id: int
    nis: str
    nama: str
    kelas: KelasType | None


@strawberry.type(name="OrangTuaProfil")
class OrangTuaProfilType:
    """Profil orang tua beserta daftar anak yang tertaut aktif."""

    orang_tua_id: int
    nama: str
    anak: list[AnakType]
