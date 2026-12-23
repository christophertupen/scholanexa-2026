from typing import Any

from .models import (
    Absensi,
    BankSoal,
    Guru,
    Jadwal,
    Kelas,
    Materi,
    MataPelajaran,
    NilaiSemester,
    NilaiSemesterRiwayat,
    OrangTua,
    PengaturanWebsite,
    PengumpulanTugas,
    Siswa,
    Tagihan,
    TahunAjaran,
    TransaksiPembayaran,
    Tugas,
    User,
)
from .utils import decimal_string, iso_date, iso_datetime, iso_time


def _timestamps(row: Any) -> dict:
    return {
        "created_at": iso_datetime(row.created_at),
        "updated_at": iso_datetime(row.updated_at),
    }


def serialize_user(user: User | None) -> dict | None:
    if user is None:
        return None

    return {
        "id": user.id,
        "avatar_url": user.avatar_url,
        "name": user.name,
        "email": user.email,
        "email_verified_at": iso_datetime(user.email_verified_at),
        "role": user.role,
        "is_active": user.is_active,
        "last_login_at": iso_datetime(user.last_login_at),
        "theme": user.theme,
        "theme_color": user.theme_color,
        **_timestamps(user),
    }


def serialize_tahun_ajaran(row: TahunAjaran) -> dict:
    return {
        "id": row.id,
        "tahun_ajaran": row.tahun_ajaran,
        "tanggal_mulai": iso_date(row.tanggal_mulai),
        "tanggal_selesai": iso_date(row.tanggal_selesai),
        "is_active": row.is_active,
        **_timestamps(row),
    }


def serialize_mata_pelajaran(row: MataPelajaran) -> dict:
    return {
        "id": row.id,
        "kode_mapel": row.kode_mapel,
        "nama_mapel": row.nama_mapel,
        "deskripsi": row.deskripsi,
        **_timestamps(row),
    }


def serialize_kelas(row: Kelas) -> dict:
    return {
        "id": row.id,
        "tahun_ajaran_id": row.tahun_ajaran_id,
        "tingkat": row.tingkat,
        "nama_kelas": row.nama_kelas,
        **_timestamps(row),
    }


def serialize_guru(row: Guru) -> dict:
    return {
        "id": row.id,
        "user_id": row.user_id,
        "nip": row.nip,
        "nama": row.nama,
        "alamat": row.alamat,
        "nomor_telepon": row.nomor_telepon,
        **_timestamps(row),
    }


def serialize_siswa(row: Siswa, with_kelas: bool = False) -> dict:
    data = {
        "id": row.id,
        "user_id": row.user_id,
        "kelas_id": row.kelas_id,
        "nis": row.nis,
        "nama": row.nama,
        "alamat": row.alamat,
        "nomor_telepon": row.nomor_telepon,
        "status": row.status,
        "catatan_khusus": row.catatan_khusus,
        **_timestamps(row),
    }

    if with_kelas:
        data["kelas"] = serialize_kelas(row.kelas) if row.kelas is not None else None

    return data


def serialize_orang_tua(row: OrangTua) -> dict:
    return {
        "id": row.id,
        "user_id": row.user_id,
        "nama": row.nama,
        "nomor_telepon": row.nomor_telepon,
        **_timestamps(row),
    }


def serialize_jadwal(
    row: Jadwal, with_kelas: bool = True, with_mata_pelajaran: bool = True
) -> dict:
    data = {
        "id": row.id,
        "kelas_id": row.kelas_id,
        "guru_id": row.guru_id,
        "mata_pelajaran_id": row.mata_pelajaran_id,
        "hari": row.hari,
        "jam_mulai": iso_time(row.jam_mulai),
        "jam_selesai": iso_time(row.jam_selesai),
        "ruang": row.ruang,
        **_timestamps(row),
    }

    if with_kelas:
        data["kelas"] = serialize_kelas(row.kelas)

    if with_mata_pelajaran:
        data["mata_pelajaran"] = serialize_mata_pelajaran(row.mata_pelajaran)

    return data


def serialize_materi(row: Materi) -> dict:
    return {
        "id": row.id,
        "guru_id": row.guru_id,
        "mata_pelajaran_id": row.mata_pelajaran_id,
        "kelas_id": row.kelas_id,
        "judul": row.judul,
        "deskripsi": row.deskripsi,
        "file_path": row.file_path,
        "file_name": row.file_name,
        "guru": serialize_guru(row.guru),
        "mata_pelajaran": serialize_mata_pelajaran(row.mata_pelajaran),
        "kelas": serialize_kelas(row.kelas),
        **_timestamps(row),
    }


def serialize_pengumpulan(
    row: PengumpulanTugas,
    with_tugas: bool = True,
    with_siswa: bool = True,
    with_dinilai: bool = True,
) -> dict:
    data = {
        "id": row.id,
        "tugas_id": row.tugas_id,
        "siswa_id": row.siswa_id,
        "file_jawaban": row.file_jawaban,
        "file_name": row.file_name,
        "waktu_kumpul": iso_datetime(row.waktu_kumpul),
        "status": row.status,
        "nilai": decimal_string(row.nilai),
        "catatan_guru": row.catatan_guru,
        "dinilai_oleh": row.dinilai_oleh,
        "dinilai_at": iso_datetime(row.dinilai_at),
        **_timestamps(row),
    }

    if with_tugas:
        data["tugas"] = serialize_tugas(row.tugas, with_relations=False)

    if with_siswa:
        data["siswa"] = serialize_siswa(row.siswa)

    if with_dinilai:
        data["dinilaiOleh"] = serialize_user(row.dinilai_oleh_user)

    return data


def serialize_tugas(
    row: Tugas, with_relations: bool = True, with_pengumpulan: bool = False
) -> dict:
    data = {
        "id": row.id,
        "guru_id": row.guru_id,
        "mata_pelajaran_id": row.mata_pelajaran_id,
        "kelas_id": row.kelas_id,
        "judul": row.judul,
        "deskripsi": row.deskripsi,
        "file_path": row.file_path,
        "file_name": row.file_name,
        "deadline": iso_datetime(row.deadline),
        **_timestamps(row),
    }

    if with_relations:
        data["guru"] = serialize_guru(row.guru)
        data["mata_pelajaran"] = serialize_mata_pelajaran(row.mata_pelajaran)
        data["kelas"] = serialize_kelas(row.kelas)

    if with_pengumpulan:
        data["pengumpulanTugas"] = [
            serialize_pengumpulan(
                item, with_tugas=False, with_siswa=True, with_dinilai=False
            )
            for item in row.pengumpulan_tugas
        ]

    return data


def serialize_riwayat(row: NilaiSemesterRiwayat) -> dict:
    return {
        "id": row.id,
        "nilai_semester_id": row.nilai_semester_id,
        "diubah_oleh": row.diubah_oleh,
        "aksi": row.aksi,
        "perubahan": row.perubahan,
        "created_at": iso_datetime(row.created_at),
    }


def serialize_nilai(
    row: NilaiSemester,
    with_relations: bool = True,
    with_riwayat: bool = True,
) -> dict:
    data = {
        "id": row.id,
        "siswa_id": row.siswa_id,
        "mata_pelajaran_id": row.mata_pelajaran_id,
        "guru_id": row.guru_id,
        "kelas_id": row.kelas_id,
        "tahun_ajaran_id": row.tahun_ajaran_id,
        "semester": row.semester,
        "nilai": decimal_string(row.nilai),
        "catatan_guru": row.catatan_guru,
        "status_lulus": row.status_lulus,
        **_timestamps(row),
    }

    if with_relations:
        data["siswa"] = serialize_siswa(row.siswa)
        data["mata_pelajaran"] = serialize_mata_pelajaran(row.mata_pelajaran)
        data["guru"] = serialize_guru(row.guru)
        data["kelas"] = serialize_kelas(row.kelas)
        data["tahun_ajaran"] = serialize_tahun_ajaran(row.tahun_ajaran)

    if with_riwayat:
        data["riwayat"] = [serialize_riwayat(item) for item in row.riwayat]

    return data


def serialize_absensi(
    row: Absensi,
    with_jadwal: bool = True,
    with_siswa: bool = True,
    with_guru: bool = True,
    jadwal_kelas: bool = True,
    jadwal_mata_pelajaran: bool = True,
) -> dict:
    data = {
        "id": row.id,
        "jadwal_id": row.jadwal_id,
        "siswa_id": row.siswa_id,
        "guru_id": row.guru_id,
        "tanggal": iso_date(row.tanggal),
        "status_kehadiran": row.status_kehadiran,
        "keterangan": row.keterangan,
        **_timestamps(row),
    }

    if with_jadwal:
        data["jadwal"] = serialize_jadwal(
            row.jadwal,
            with_kelas=jadwal_kelas,
            with_mata_pelajaran=jadwal_mata_pelajaran,
        )

    if with_siswa:
        data["siswa"] = serialize_siswa(row.siswa)

    if with_guru:
        data["guru"] = serialize_guru(row.guru)

    return data


def serialize_bank_soal(row: BankSoal) -> dict:
    return {
        "id": row.id,
        "guru_id": row.guru_id,
        "mata_pelajaran_id": row.mata_pelajaran_id,
        "judul": row.judul,
        "deskripsi": row.deskripsi,
        "file_path": row.file_path,
        "file_name": row.file_name,
        "guru": serialize_guru(row.guru),
        "mata_pelajaran": serialize_mata_pelajaran(row.mata_pelajaran),
        **_timestamps(row),
    }


def serialize_transaksi(
    row: TransaksiPembayaran, with_orang_tua: bool = False, with_tagihan: bool = False
) -> dict:
    mentah = row.midtrans_response if isinstance(row.midtrans_response, dict) else {}
    tagihan_ids = mentah.get("tagihan_ids")

    if not isinstance(tagihan_ids, list) or not tagihan_ids:
        tagihan_ids = [row.tagihan_id]

    data = {
        "id": row.id,
        "tagihan_id": row.tagihan_id,
        "tagihan_ids": [int(item) for item in tagihan_ids],
        "orang_tua_id": row.orang_tua_id,
        "order_id": row.order_id,
        "midtrans_transaction_id": row.midtrans_transaction_id,
        "snap_token": row.snap_token,
        "snap_redirect_url": mentah.get("redirect_url"),
        "gross_amount": row.gross_amount,
        "payment_type": row.payment_type,
        "transaction_status": row.transaction_status,
        "fraud_status": row.fraud_status,
        "midtrans_response": row.midtrans_response,
        "expired_at": iso_datetime(row.expired_at),
        "paid_at": iso_datetime(row.paid_at),
        **_timestamps(row),
    }

    if with_tagihan:
        data["tagihan"] = serialize_tagihan(row.tagihan, with_transaksi=False)

    if with_orang_tua:
        data["orang_tua"] = serialize_orang_tua(row.orang_tua)

    return data


def serialize_tagihan(
    row: Tagihan,
    with_transaksi: bool = False,
    with_override: bool = False,
    transaksi_with_orang_tua: bool = False,
) -> dict:
    data = {
        "id": row.id,
        "siswa_id": row.siswa_id,
        "jenis": row.jenis,
        "periode": row.periode,
        "nominal": row.nominal,
        "jatuh_tempo": iso_date(row.jatuh_tempo),
        "status": row.status,
        "paid_at": iso_datetime(row.paid_at),
        "dioverride_oleh": row.dioverride_oleh,
        "override_at": iso_datetime(row.override_at),
        "override_alasan": row.override_alasan,
        "siswa": serialize_siswa(row.siswa, with_kelas=True),
        **_timestamps(row),
    }

    if with_transaksi:
        data["transaksiPembayaran"] = [
            serialize_transaksi(item, with_orang_tua=transaksi_with_orang_tua)
            for item in row.transaksi_pembayaran
        ]

    if with_override:
        data["dioverrideOleh"] = serialize_user(row.dioverride_oleh_user)

    return data


def serialize_pengaturan(row: PengaturanWebsite) -> dict:
    return {
        "id": row.id,
        "nama_website": row.nama_website,
        "logo": row.logo,
        "favicon": row.favicon,
        "hero_title": row.hero_title,
        "hero_subtitle": row.hero_subtitle,
        "hero_image": row.hero_image,
        "nomor_whatsapp": row.nomor_whatsapp,
        "email": row.email,
        "alamat": row.alamat,
        "jam_operasional": row.jam_operasional,
        **_timestamps(row),
    }
