from datetime import date, datetime, time
from decimal import Decimal

from sqlalchemy import (
    JSON,
    Boolean,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    Numeric,
    String,
    Text,
    Time,
    Uuid,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    avatar_url: Mapped[str | None] = mapped_column(String(255))
    name: Mapped[str] = mapped_column(String(255))
    email: Mapped[str] = mapped_column(String(255), unique=True)
    email_verified_at: Mapped[datetime | None] = mapped_column(DateTime)
    password: Mapped[str] = mapped_column(String(255))
    role: Mapped[str] = mapped_column(String(255), default="siswa")
    is_active: Mapped[bool] = mapped_column(Boolean, default=False)
    last_login_at: Mapped[datetime | None] = mapped_column(DateTime)
    remember_token: Mapped[str | None] = mapped_column(String(100))
    theme: Mapped[str | None] = mapped_column(String(255))
    theme_color: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class EmailOtp(Base):
    __tablename__ = "email_otps"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    purpose: Mapped[str] = mapped_column(String(255))
    email_target: Mapped[str] = mapped_column(String(255))
    code_hash: Mapped[str] = mapped_column(String(255))
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    attempts: Mapped[int] = mapped_column(Integer, default=0)
    last_sent_at: Mapped[datetime | None] = mapped_column(DateTime)
    consumed_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class ApiSession(Base):
    __tablename__ = "api_sessions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    jti: Mapped[str] = mapped_column(String(64), unique=True)
    device_name: Mapped[str | None] = mapped_column(String(255))
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)


class TahunAjaran(Base):
    __tablename__ = "tahun_ajaran"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tahun_ajaran: Mapped[str] = mapped_column(String(20), unique=True)
    tanggal_mulai: Mapped[date] = mapped_column(Date)
    tanggal_selesai: Mapped[date] = mapped_column(Date)
    is_active: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class MataPelajaran(Base):
    __tablename__ = "mata_pelajaran"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    kode_mapel: Mapped[str] = mapped_column(String(20), unique=True)
    nama_mapel: Mapped[str] = mapped_column(String(100))
    deskripsi: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class Kelas(Base):
    __tablename__ = "kelas"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tahun_ajaran_id: Mapped[int] = mapped_column(ForeignKey("tahun_ajaran.id"))
    tingkat: Mapped[int] = mapped_column(Integer)
    nama_kelas: Mapped[str] = mapped_column(String(50))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    tahun_ajaran: Mapped["TahunAjaran"] = relationship(lazy="raise")


class Guru(Base):
    __tablename__ = "guru"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    nip: Mapped[str] = mapped_column(String(30), unique=True)
    nama: Mapped[str] = mapped_column(String(255))
    alamat: Mapped[str | None] = mapped_column(Text)
    nomor_telepon: Mapped[str] = mapped_column(String(20), unique=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class GuruMataPelajaran(Base):
    __tablename__ = "guru_mata_pelajaran"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class Siswa(Base):
    __tablename__ = "siswa"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    kelas_id: Mapped[int | None] = mapped_column(ForeignKey("kelas.id"))
    nis: Mapped[str] = mapped_column(String(20), unique=True)
    nama: Mapped[str] = mapped_column(String(255))
    alamat: Mapped[str | None] = mapped_column(Text)
    nomor_telepon: Mapped[str | None] = mapped_column(String(20))
    status: Mapped[str] = mapped_column(String(255), default="aktif")
    catatan_khusus: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    kelas: Mapped["Kelas | None"] = relationship(lazy="raise")


class OrangTua(Base):
    __tablename__ = "orang_tua"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    nama: Mapped[str] = mapped_column(String(255))
    nomor_telepon: Mapped[str | None] = mapped_column(String(20))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class SiswaOrangTua(Base):
    __tablename__ = "siswa_orang_tua"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    siswa_id: Mapped[int] = mapped_column(ForeignKey("siswa.id"))
    orang_tua_id: Mapped[int] = mapped_column(ForeignKey("orang_tua.id"))
    status: Mapped[str] = mapped_column(String(255), default="pending")
    verified_at: Mapped[datetime | None] = mapped_column(DateTime)
    verified_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    linked_via: Mapped[str] = mapped_column(String(255), default="nis")
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class Jadwal(Base):
    __tablename__ = "jadwal"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    kelas_id: Mapped[int] = mapped_column(ForeignKey("kelas.id"))
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    hari: Mapped[str] = mapped_column(String(255))
    jam_mulai: Mapped[time] = mapped_column(Time)
    jam_selesai: Mapped[time] = mapped_column(Time)
    ruang: Mapped[str | None] = mapped_column(String(50))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    kelas: Mapped["Kelas"] = relationship(lazy="raise")
    mata_pelajaran: Mapped["MataPelajaran"] = relationship(lazy="raise")
    guru: Mapped["Guru"] = relationship(lazy="raise")


class Materi(Base):
    __tablename__ = "materi"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    kelas_id: Mapped[int] = mapped_column(ForeignKey("kelas.id"))
    judul: Mapped[str] = mapped_column(String(255))
    deskripsi: Mapped[str | None] = mapped_column(Text)
    file_path: Mapped[str | None] = mapped_column(String(500))
    file_name: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    guru: Mapped["Guru"] = relationship(lazy="raise")
    mata_pelajaran: Mapped["MataPelajaran"] = relationship(lazy="raise")
    kelas: Mapped["Kelas"] = relationship(lazy="raise")


class Tugas(Base):
    __tablename__ = "tugas"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    kelas_id: Mapped[int] = mapped_column(ForeignKey("kelas.id"))
    judul: Mapped[str] = mapped_column(String(255))
    deskripsi: Mapped[str | None] = mapped_column(Text)
    file_path: Mapped[str | None] = mapped_column(String(500))
    file_name: Mapped[str | None] = mapped_column(String(255))
    deadline: Mapped[datetime] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    guru: Mapped["Guru"] = relationship(lazy="raise")
    mata_pelajaran: Mapped["MataPelajaran"] = relationship(lazy="raise")
    kelas: Mapped["Kelas"] = relationship(lazy="raise")
    pengumpulan_tugas: Mapped[list["PengumpulanTugas"]] = relationship(
        back_populates="tugas", lazy="raise", cascade="all, delete-orphan", passive_deletes=True
    )


class PengumpulanTugas(Base):
    __tablename__ = "pengumpulan_tugas"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tugas_id: Mapped[int] = mapped_column(ForeignKey("tugas.id"))
    siswa_id: Mapped[int] = mapped_column(ForeignKey("siswa.id"))
    file_jawaban: Mapped[str] = mapped_column(String(500))
    file_name: Mapped[str | None] = mapped_column(String(255))
    waktu_kumpul: Mapped[datetime] = mapped_column(DateTime)
    status: Mapped[str] = mapped_column(String(255), default="dikumpulkan")
    nilai: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    catatan_guru: Mapped[str | None] = mapped_column(Text)
    dinilai_oleh: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    dinilai_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    tugas: Mapped["Tugas"] = relationship(back_populates="pengumpulan_tugas", lazy="raise")
    siswa: Mapped["Siswa"] = relationship(lazy="raise")
    dinilai_oleh_user: Mapped["User | None"] = relationship(
        foreign_keys=[dinilai_oleh], lazy="raise"
    )


class NilaiSemester(Base):
    __tablename__ = "nilai_semester"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    siswa_id: Mapped[int] = mapped_column(ForeignKey("siswa.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    kelas_id: Mapped[int] = mapped_column(ForeignKey("kelas.id"))
    tahun_ajaran_id: Mapped[int] = mapped_column(ForeignKey("tahun_ajaran.id"))
    semester: Mapped[str] = mapped_column(String(255))
    nilai: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    catatan_guru: Mapped[str | None] = mapped_column(Text)
    status_lulus: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    siswa: Mapped["Siswa"] = relationship(lazy="raise")
    mata_pelajaran: Mapped["MataPelajaran"] = relationship(lazy="raise")
    guru: Mapped["Guru"] = relationship(lazy="raise")
    kelas: Mapped["Kelas"] = relationship(lazy="raise")
    tahun_ajaran: Mapped["TahunAjaran"] = relationship(lazy="raise")
    riwayat: Mapped[list["NilaiSemesterRiwayat"]] = relationship(
        back_populates="nilai_semester",
        lazy="raise",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )


class NilaiSemesterRiwayat(Base):
    __tablename__ = "nilai_semester_riwayat"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nilai_semester_id: Mapped[int] = mapped_column(ForeignKey("nilai_semester.id"))
    diubah_oleh: Mapped[int] = mapped_column(ForeignKey("users.id"))
    aksi: Mapped[str] = mapped_column(String(255))
    perubahan: Mapped[dict | None] = mapped_column(JSON)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)

    nilai_semester: Mapped["NilaiSemester"] = relationship(
        back_populates="riwayat", lazy="raise"
    )


class Absensi(Base):
    __tablename__ = "absensi"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    jadwal_id: Mapped[int] = mapped_column(ForeignKey("jadwal.id"))
    siswa_id: Mapped[int] = mapped_column(ForeignKey("siswa.id"))
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    tanggal: Mapped[date] = mapped_column(Date)
    status_kehadiran: Mapped[str] = mapped_column(String(255))
    keterangan: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    jadwal: Mapped["Jadwal"] = relationship(lazy="raise")
    siswa: Mapped["Siswa"] = relationship(lazy="raise")
    guru: Mapped["Guru"] = relationship(lazy="raise")


class BankSoal(Base):
    __tablename__ = "bank_soal"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    guru_id: Mapped[int] = mapped_column(ForeignKey("guru.id"))
    mata_pelajaran_id: Mapped[int] = mapped_column(ForeignKey("mata_pelajaran.id"))
    judul: Mapped[str] = mapped_column(String(255))
    deskripsi: Mapped[str] = mapped_column(Text)
    file_path: Mapped[str | None] = mapped_column(String(500))
    file_name: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    guru: Mapped["Guru"] = relationship(lazy="raise")
    mata_pelajaran: Mapped["MataPelajaran"] = relationship(lazy="raise")


class Tagihan(Base):
    __tablename__ = "tagihan"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    siswa_id: Mapped[int] = mapped_column(ForeignKey("siswa.id"))
    jenis: Mapped[str] = mapped_column(String(255))
    periode: Mapped[str | None] = mapped_column(String(7))
    nominal: Mapped[int] = mapped_column(Integer)
    jatuh_tempo: Mapped[date] = mapped_column(Date)
    status: Mapped[str] = mapped_column(String(255), default="belum")
    paid_at: Mapped[datetime | None] = mapped_column(DateTime)
    dioverride_oleh: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    override_at: Mapped[datetime | None] = mapped_column(DateTime)
    override_alasan: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    siswa: Mapped["Siswa"] = relationship(lazy="raise")
    transaksi_pembayaran: Mapped[list["TransaksiPembayaran"]] = relationship(
        back_populates="tagihan", lazy="raise"
    )
    dioverride_oleh_user: Mapped["User | None"] = relationship(
        foreign_keys=[dioverride_oleh], lazy="raise"
    )


class TransaksiPembayaran(Base):
    __tablename__ = "transaksi_pembayaran"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tagihan_id: Mapped[int] = mapped_column(ForeignKey("tagihan.id"))
    orang_tua_id: Mapped[int] = mapped_column(ForeignKey("orang_tua.id"))
    order_id: Mapped[str] = mapped_column(String(100), unique=True)
    midtrans_transaction_id: Mapped[str | None] = mapped_column(String(100))
    snap_token: Mapped[str | None] = mapped_column(String(255))
    gross_amount: Mapped[int] = mapped_column(Integer)
    payment_type: Mapped[str | None] = mapped_column(String(50))
    transaction_status: Mapped[str | None] = mapped_column(String(30))
    fraud_status: Mapped[str | None] = mapped_column(String(30))
    midtrans_response: Mapped[dict | None] = mapped_column(JSON)
    expired_at: Mapped[datetime | None] = mapped_column(DateTime)
    paid_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)

    tagihan: Mapped["Tagihan"] = relationship(back_populates="transaksi_pembayaran", lazy="raise")
    orang_tua: Mapped["OrangTua"] = relationship(lazy="raise")


class BiayaSekolah(Base):
    __tablename__ = "biaya_sekolah"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tahun_ajaran_id: Mapped[int] = mapped_column(ForeignKey("tahun_ajaran.id"))
    tingkat: Mapped[int] = mapped_column(Integer)
    jenis: Mapped[str] = mapped_column(String(255))
    nominal: Mapped[int] = mapped_column(Integer)
    keterangan: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class PengaturanWebsite(Base):
    __tablename__ = "pengaturan_website"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nama_website: Mapped[str] = mapped_column(String(255))
    logo: Mapped[str | None] = mapped_column(String(500))
    favicon: Mapped[str | None] = mapped_column(String(500))
    hero_title: Mapped[str | None] = mapped_column(String(255))
    hero_subtitle: Mapped[str | None] = mapped_column(String(255))
    hero_image: Mapped[str | None] = mapped_column(String(500))
    nomor_whatsapp: Mapped[str | None] = mapped_column(String(20))
    email: Mapped[str | None] = mapped_column(String(255))
    alamat: Mapped[str | None] = mapped_column(Text)
    jam_operasional: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class Role(Base):
    __tablename__ = "roles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    guard_name: Mapped[str] = mapped_column(String(255))
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)


class ModelHasRole(Base):
    __tablename__ = "model_has_roles"

    role_id: Mapped[int] = mapped_column(ForeignKey("roles.id"), primary_key=True)
    model_type: Mapped[str] = mapped_column(String(255), primary_key=True)
    model_id: Mapped[int] = mapped_column(Integer, primary_key=True)


class Activity(Base):
    __tablename__ = "activity_log"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    log_name: Mapped[str | None] = mapped_column(String(255))
    description: Mapped[str] = mapped_column(Text)
    subject_type: Mapped[str | None] = mapped_column(String(255))
    subject_id: Mapped[int | None] = mapped_column(Integer)
    causer_type: Mapped[str | None] = mapped_column(String(255))
    causer_id: Mapped[int | None] = mapped_column(Integer)
    properties: Mapped[dict | None] = mapped_column(JSON)
    event: Mapped[str | None] = mapped_column(String(255))
    batch_uuid: Mapped[str | None] = mapped_column(Uuid)
    created_at: Mapped[datetime | None] = mapped_column(DateTime)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime)
