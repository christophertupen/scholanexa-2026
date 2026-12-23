from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class ApiModel(BaseModel):
    model_config = ConfigDict(extra="ignore")


class LoginIn(ApiModel):
    email: str
    password: str


class RegisterIn(ApiModel):
    role: str
    name: str = Field(min_length=1, max_length=255)
    email: str
    password: str
    password_confirmation: str
    nis: str = Field(min_length=1, max_length=20)
    alamat: str | None = Field(default=None, max_length=1000)
    nomor_telepon: str | None = Field(default=None, max_length=20)


class VerifyOtpIn(ApiModel):
    email: str
    code: str


class ResendOtpIn(ApiModel):
    email: str


class ChangeEmailRequestIn(ApiModel):
    email: str


class ChangeEmailVerifyIn(ApiModel):
    email: str
    code: str


class ForgotPasswordIn(ApiModel):
    email: str


class ResetPasswordIn(ApiModel):
    email: str
    code: str
    password: str
    password_confirmation: str


class GoogleLoginIn(ApiModel):
    id_token: str = Field(min_length=10)
    role: str | None = None
    nis: str | None = Field(default=None, max_length=20)


class MateriIn(ApiModel):
    guru_id: int
    mata_pelajaran_id: int
    kelas_id: int
    judul: str = Field(max_length=255)
    deskripsi: str | None = None
    file_path: str | None = Field(default=None, max_length=500)
    file_name: str | None = Field(default=None, max_length=255)


class TugasIn(MateriIn):
    deadline: datetime


class PengumpulanTugasIn(ApiModel):
    tugas_id: int
    siswa_id: int
    file_jawaban: str = Field(default="", max_length=500)
    file_name: str | None = Field(default=None, max_length=255)
    waktu_kumpul: datetime
    status: Literal["dikumpulkan", "terlambat", "dinilai"]
    nilai: float | None = Field(default=None, ge=0, le=100)
    catatan_guru: str | None = None
    dinilai_oleh: int | None = None
    dinilai_at: datetime | None = None


class NilaiTugasIn(ApiModel):
    nilai: float = Field(ge=0, le=100)
    catatan_guru: str | None = None


class BankSoalIn(ApiModel):
    guru_id: int
    mata_pelajaran_id: int
    judul: str = Field(max_length=255)
    deskripsi: str
    file_path: str | None = Field(default=None, max_length=500)
    file_name: str | None = Field(default=None, max_length=255)


class NilaiSemesterIn(ApiModel):
    siswa_id: int
    mata_pelajaran_id: int
    guru_id: int
    kelas_id: int
    tahun_ajaran_id: int
    semester: Literal["ganjil", "genap"]
    nilai: float = Field(ge=0, le=100)
    catatan_guru: str | None = None
    status_lulus: Literal["lulus", "tidak_lulus"] | None = None


class AbsensiIn(ApiModel):
    jadwal_id: int
    siswa_id: int
    guru_id: int
    tanggal: date
    status_kehadiran: Literal["hadir", "sakit", "izin", "alpa"]
    keterangan: str | None = Field(default=None, max_length=255)


class AbsensiItemIn(ApiModel):
    siswa_id: int
    status_kehadiran: Literal["hadir", "sakit", "izin", "alpa"]
    keterangan: str | None = None


class AbsensiBulkIn(ApiModel):
    jadwal_id: int
    tanggal: date
    items: list[AbsensiItemIn] = Field(min_length=1)


class TagihanStoreIn(ApiModel):
    siswa_id: int
    jenis: Literal["spp", "buku", "seragam"]
    periode: str | None = Field(
        default=None,
        max_length=7,
        pattern=r"^\d{4}-(0[1-9]|1[0-2])$",
    )


class TagihanUpdateIn(ApiModel):
    status: Literal["belum", "lunas"]
    override_alasan: str | None = None


class PembayaranIn(ApiModel):
    tagihan_id: int
    orang_tua_id: int
    order_id: str | None = Field(default=None, max_length=100)
    midtrans_transaction_id: str | None = Field(default=None, max_length=100)
    snap_token: str | None = None
    gross_amount: int | None = Field(default=None, ge=0)
    payment_type: str | None = Field(default=None, max_length=50)
    transaction_status: str | None = Field(default=None, max_length=30)
    fraud_status: str | None = Field(default=None, max_length=30)
    midtrans_response: dict | None = None
    expired_at: datetime | None = None
    paid_at: datetime | None = None


class CheckoutPembayaranIn(ApiModel):
    """Tagihan yang dipilih orang tua dalam satu sesi pembayaran."""

    tagihan_ids: list[int] = Field(min_length=1, max_length=20)


class PengaturanWebsiteIn(ApiModel):
    nama_website: str = Field(max_length=255)
    logo: str | None = Field(default=None, max_length=500)
    favicon: str | None = Field(default=None, max_length=500)
    hero_title: str | None = Field(default=None, max_length=255)
    hero_subtitle: str | None = Field(default=None, max_length=255)
    hero_image: str | None = Field(default=None, max_length=500)
    nomor_whatsapp: str | None = Field(default=None, max_length=20)
    email: str | None = Field(default=None, max_length=255)
    alamat: str | None = None
    jam_operasional: str | None = Field(default=None, max_length=255)
