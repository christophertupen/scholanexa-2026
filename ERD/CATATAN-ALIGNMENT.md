# Catatan Alignment ScholaNexa ↔ ERD

Tanggal: 20 November 2026

Dokumen ini merangkum hasil audit dan implementasi penyelarasan seluruh migration, seeder, model, dan lapisan aplikasi dengan kelima diagram ERD yang ada di folder ini.

## 1. Sumber acuan ERD

| Diagram | File | Keterangan |
|---|---|---|
| ERD 1 | `ERD_1_Identitas_dan_Data_Master.png` / `.drawio.xml` | Identitas & data master. XML editabel, bisa dibaca langsung. |
| ERD 2 | `ERD_2_Materi_dan_Tugas.png` / `.draw.io.xml` | Materi & tugas. XML hanya membungkus PNG; ditranskrip manual. |
| ERD 3 | `ERD_3_Nilai_Semester.png` / `.drawio.xml` | Nilai semester. XML hanya membungkus PNG; ditranskrip manual. |
| ERD 4 | `ERD_4_Absensi_dan_Bank_Soal.png` / `.drawio.xml` | Absensi & bank soal. XML editabel. |
| ERD 5 | `ERD_5_Keuangan_dan_Pengaturan_website.png` / `.drawio.xml` | Keuangan & pengaturan website. XML hanya membungkus PNG; ditranskrip manual. |

Keputusan: **ERD menjadi acuan tunggal** untuk nama tabel, field, tipe data, PK/FK/UK, dan relasi. Penyesuaian tambahan (timestamp Laravel, index unik, aturan FK ON DELETE) dipertahankan sebagai hardening dan tidak mengubah makna ERD.

## 2. Cakupan tabel

Seluruh tabel domain ERD sudah hadir di migration dan terverifikasi dengan `SHOW TABLES`:

`users`, `tahun_ajaran`, `mata_pelajaran`, `kelas`, `guru`, `siswa`, `orang_tua`, `siswa_orang_tua`, `guru_mata_pelajaran`, `jadwal`, `materi`, `tugas`, `pengumpulan_tugas`, `nilai_semester`, `nilai_semester_riwayat`, `absensi`, `bank_soal`, `tagihan`, `transaksi_pembayaran`, `biaya_sekolah`, `pengaturan_website`, `email_otps`, `roles` (23 tabel domain).

Tabel teknis Laravel/Spatie (`migrations`, `sessions`, `cache`, `jobs`, `permissions`, `model_has_roles`, dll.) bersifat pendukung dan tidak termasuk ERD.

## 3. Perbaikan migration & model

- `pengumpulan_tugas.nilai` dan `nilai_semester.nilai`: `float` → **`decimal(5,2)`** sesuai ERD. Terverifikasi di database: `decimal(5,2)`.
- Cast model terkait diubah ke `decimal:2`.
- `User`: fillable ditambah `role`, `is_active`, `last_login_at`; cast `boolean` dan `datetime` ditambahkan.
- `User::booted()` menyinkronkan role Spatie dari kolom `users.role` setiap kali user disimpan.
- `canAccessPanel()` hanya mengizinkan `admin`, `akademik`, `guru` dengan `is_active = true`.
- Relasi Eloquent dua arah ditambahkan di User, TahunAjaran, MataPelajaran, Kelas, Guru, Siswa, OrangTua, SiswaOrangTua, GuruMataPelajaran, Jadwal, Materi, Tugas, PengumpulanTugas, NilaiSemester, NilaiSemesterRiwayat, Absensi, BankSoal, Tagihan, TransaksiPembayaran, BiayaSekolah, PengaturanWebsite, EmailOtp.
- Cast tambahan untuk field tanggal, boolean, array/JSON, dan decimal di model terkait.

### Catatan penting `nilai_semester_riwayat`

- Berfungsi sebagai **logbook/CCTV perubahan nilai**.
- Kolom aksi bernama **`aksi`** dengan enum `dibuat`, `diubah`.
- Label `aksis` di ERD 3 adalah typo; tidak dipakai di kode.
- **Tidak** ditambahkan kolom `catatan_guru` di tabel riwayat.
- Resource Filament-nya dibuat **read-only** (`canCreate`, `canEdit`, `canDelete` → false).

## 4. Seeder

`DatabaseSeeder` memanggil seeder dalam urutan dependensi:

1. `RoleSeeder` — 5 role ERD: `admin`, `akademik`, `guru`, `siswa`, `orang_tua`.
2. `UserSeeder` — 13 akun demo.
3. Master: `TahunAjaranSeeder`, `MataPelajaranSeeder`, `KelasSeeder`, `GuruSeeder`, `SiswaSeeder`, `OrangTuaSeeder`, `GuruMataPelajaranSeeder`, `JadwalSeeder`, `BiayaSekolahSeeder`.
4. `TagihanSeeder`, `PengaturanWebsiteSeeder`.
5. Demo: `MateriSeeder`, `TugasSeeder`, `PengumpulanTugasSeeder`, `NilaiSemesterSeeder`, `AbsensiSeeder`, `BankSoalSeeder`.

### Akun demo (password: `password`)

| Role | Email |
|---|---|
| admin | `admin@admin.com` |
| akademik | `akademik@scholanexa.test` |
| guru | `guru1@scholanexa.test`, `guru2@scholanexa.test`, `guru3@scholanexa.test` |
| siswa | `siswa1@scholanexa.test` … `siswa6@scholanexa.test` |
| orang_tua | `orangtua1@scholanexa.test`, `orangtua2@scholanexa.test` |

Konfigurasi Filament Shield: `super_admin` diganti menjadi **`admin`** di `config/filament-shield.php`, sehingga role ERD `admin` merangkap super admin Shield.

## 5. Lapisan aplikasi

### Filament Resource (22 resource)

Dikelompokkan menjadi: **Data Master**, **Akademik**, **Keuangan**, **Pengaturan**, **Sistem**, plus `UserResource` dan resource bawaan Shield (`RoleResource`, activity log).

- Setiap resource punya halaman `List`, `Create`, `Edit`.
- Field: relationship select, enum select, date/datetime/time picker, numeric, textarea, toggle, key-value (JSON).
- Nilai riwayat read-only; `UserResource` memakai kolom `role`, `is_active`, `last_login_at` (bukan duplikat field `roles` Spatie).

### Policy

- `BasePolicy` berisi semua method standar (`viewAny`, `view`, `create`, `update`, `delete`, `restore`, `forceDelete`, `replicate`, `reorder`, dll.) dengan pengecekan `$user->hasAnyRole($roles)`.
- Akses: `admin` + `akademik` untuk master/keuangan; `admin` + `akademik` + `guru` untuk modul akademik; `admin` saja untuk User, Role, EmailOtp; `admin` + `akademik` untuk activity log.
- `shield:generate` pada `project:init` dan `project:update` memakai `--ignore-existing-policies` supaya policy role-based tidak ditimpa.

### Service

| Service | Fungsi |
|---|---|
| `NilaiSemesterService` | Simpan/create/update nilai dalam transaksi DB + catat `NilaiSemesterRiwayat` dengan `aksi` `dibuat`/`diubah` dan diff `perubahan`. |
| `TagihanService` | Generate tagihan dari `biaya_sekolah` sesuai tahun ajaran aktif & tingkat kelas; `firstOrCreate` mencegah duplikat. |
| `AbsensiService` | Catat satu baris atau bulk absensi per jadwal + tanggal (`updateOrCreate`). |
| `PembayaranService` | Catat transaksi; jika status `settlement`/`capture`, tagihan ditandai `lunas`. |

### REST API

Semua route memakai middleware `web`, `auth`, dan role:

- `admin|akademik|guru`: `materi`, `tugas`, `pengumpulan-tugas`, `bank-soal`, `nilai-semester`, `absensi` (termasuk `POST absensi/bulk`).
- `admin|akademik`: `tagihan`, `pembayaran`, `pengaturan-website` (GET/PUT).

Middleware alias Spatie (`role`, `permission`, `role_or_permission`) didaftarkan di `bootstrap/app.php`; guest diarahkan ke `filament.admin.auth.login`.

## 6. Validasi yang sudah dijalankan

Semua perintah dijalankan di dalam container Docker (`docker compose exec -T php ...`).

| Perintah | Hasil |
|---|---|
| `docker compose up -d --build` | php, nginx, db sehat |
| `php artisan migrate:fresh --seed --force` | Sukses, 19 seeder jalan |
| `php artisan project:init` | Sukses dari nol (migrate → shield → seed → optimize:clear) |
| `php artisan test` | **16 passed, 95 assertions** |
| `./vendor/bin/pint --test` | **240 files PASS** |
| `php artisan tinker` (cek skema & role) | `decimal(5,2)` untuk dua kolom nilai; distribusi user: admin 1, akademik 1, guru 3, siswa 6, orang_tua 2 |

### Daftar test

- `ScholaNexaSeederTest` — role, master data, demo data, akun admin aktif & punya role Spatie.
- `NilaiSemesterServiceTest` — riwayat `dibuat` saat create, riwayat `diubah` + diff nilai saat update.
- `TagihanServiceTest` — nominal sesuai biaya sekolah & tingkat, tidak ada tagihan ganda.
- `ApiFlowTest` — semua endpoint show, nilai + riwayat via API, pembayaran → lunas, gating siswa dan guru.
- `FilamentResourceSmokeTest` — semua resource index/create bisa dibuka admin, guru hanya akademik, siswa ditolak dari panel.

## 7. Status

- Semua perubahan **belum di-commit** (masih working tree).
- Tidak ada sisa string `aksis` di `app/` maupun `database/`.
- Tidak ada lagi tipe `float` untuk field `nilai` di migration.
- Runtime aplikasi sudah memakai **PostgreSQL 16**; REST API dilayani **FastAPI** di balik nginx (lihat bagian 12).

## 8. Cara reproduce

```bash
cd /root/perkuliahan/pemrograman_web/scholanexa
docker compose up -d --build
docker compose exec -T php php artisan project:init     # reset + seed PostgreSQL
docker compose exec -T php php artisan test
docker compose exec -T php ./vendor/bin/pint --test
curl -sk https://scholanexa.test/api/health
```

## 9. Catatan hashing password (23 November 2026)

- Driver hashing default diubah ke **argon2id** lewat `HASH_DRIVER=argon2id` (`.env`, `.env.example`, `phpunit.xml`) dan `config/hashing.php` yang membaca `env('HASH_DRIVER', 'bcrypt')`.
- Setelah driver diganti, **password lama yang di-hash dengan bcrypt tidak lagi diverifikasi sebagai hash yang valid** oleh driver baru. Karena ini environment development, jalankan `php artisan migrate:fresh --seed --force` agar akun demo memakai hash argon2id.
- **Jangan** menjalankan `migrate:fresh --seed --force` pada database produksi; untuk produksi diperlukan migrasi/strategi rehash terpisah.
- Tabel `email_otps` hanya diisi oleh sistem (OtpService). Resource Filament-nya bersifat hanya-lihat: tanpa form create/edit, tanpa kolom `code_hash`, dan tanpa aksi hapus.

## 10. Brief tugas: modul OTP registrasi & hashing password (23 November 2026)

Konteks: proyek Laravel ScholaNexa (Docker, Filament, Spatie/Shield). Semua perintah dijalankan di dalam container dengan `docker compose exec -T php ...`. ERD tetap menjadi acuan tunggal untuk nama tabel dan field. Tujuan: perbaiki modul OTP registrasi dan hashing password sesuai keputusan berikut, tanpa mengubah hal lain.

### Keputusan desain

1. Alur registrasi: email + password → password di-hash dengan **Argon2id** → sistem membuat OTP 6 digit, menyimpan **hash-nya**, mengirim ke email → user punya **5 menit** dan **maksimal 3 percobaan**.
2. Tabel `email_otps` diisi **oleh sistem**, bukan manual. Semua kolomnya (`code_hash`, `expires_at`, `attempts`, `last_sent_at`, `consumed_at`) dibuat/diubah otomatis oleh `OtpService`. Tidak boleh ada form create/edit di Filament.

### Lingkup tugas

1. **Batas percobaan OTP = 3.** Di `app/Services/OtpService.php`, `MAX_ATTEMPTS` → `3`. Pertahankan masa berlaku 5 menit, OTP disimpan dengan `Hash::make`, jeda kirim ulang 60 detik, dan penghapusan OTP lama yang belum dipakai saat OTP baru dibuat. Test penguncian: salah 3 kali masih `422`, percobaan ke-4 (meski kode benar) `429`.
2. **Password Argon2id.** `HASH_DRIVER=argon2id` di `.env`, `.env.example`, dan environment test (`phpunit.xml` / `.env.testing`). Config hashing membaca `env('HASH_DRIVER', 'bcrypt')`. Cek dukungan `PASSWORD_ARGON2ID` di image PHP; jika tidak tersedia, jelaskan perubahan Dockerfile yang dibutuhkan dan jangan mengarang solusi. Pastikan semua password dibuat dengan `Hash::make()` atau cast `hashed`, tanpa hash bcrypt hardcoded (`grep -rn '$2y$' app database tests`). Hindari hashing dua kali: `User` memakai cast `hashed`, controller memakai `Hash::make`; Laravel melewati nilai yang sudah ter-hash. Tambah test `Hash::info($user->password)['algoName'] === 'argon2id'`. Catat pula bahwa password bcrypt lama tidak valid dan `migrate:fresh --seed --force` hanya untuk development, bukan produksi.
3. **EmailOtpResource hanya-lihat.** `canCreate()`, `canEdit()`, `canDelete()` → `false`. Hapus page create/edit beserta filenya. Tampilkan user, purpose, `email_target`, `expires_at`, `attempts`, `last_sent_at`, `consumed_at`, serta kolom Status (Terpakai / Kedaluwarsa / Menunggu) dari `consumed_at` dan `expires_at`. Hapus `code_hash` dari tabel, nonaktifkan hapus massal, dan batasi akses index ke role `admin` (`create/update/delete` di `EmailOtpPolicy` → `false`).
4. **Test terpengaruh.** `FilamentResourceSmokeTest`: kecualikan create untuk EmailOtpResource, pastikan URL create tidak tersedia (`404/403`) dan index tetap `200` untuk admin. Tambah test bahwa non-admin tidak bisa membuka index EmailOtpResource.

### Batasan

- Jangan mengubah migration, struktur tabel, nama kolom, atau ERD.
- Jangan mengubah alur registrasi/verifikasi selain batas percobaan.
- Jangan mengganti library atau menambah dependency baru tanpa alasan kuat; jika perlu, jelaskan dulu.
- Ikuti gaya kode yang ada (Pint).

### Validasi yang diminta

```bash
docker compose exec -T php php artisan migrate:fresh --seed --force
docker compose exec -T php php artisan test
docker compose exec -T php ./vendor/bin/pint --test
```

Tambahan: login panel sebagai `admin@admin.com` / `password`, buka menu Email Otps — tombol "New email otp" tidak ada dan kolom `code_hash` tidak tampil.

### Status implementasi per subtugas (per 23 November 2026)

| Subtugas | Status | Keterangan |
|---|---|---|
| 1. Batas percobaan OTP = 3 | **Belum dikerjakan** | `app/Services/OtpService.php`, `AuthController`/route registrasi, dan test lockout OTP **tidak ditemukan** di repo. Tidak dibuat dari nol karena akan membentuk alur baru di luar batasan "jangan mengubah hal lain". Perlu konfirmasi sumber/branch atau izin untuk membuatnya. |
| 2. Password Argon2id | Selesai | `HASH_DRIVER=argon2id` di `.env`, `.env.example`, `phpunit.xml`; `config/hashing.php` (nama file yang benar untuk Laravel, bukan `config/hash.php`) dipublish; `PASSWORD_ARGON2ID` tersedia di image (tanpa perubahan Dockerfile); test algo `argon2id` ditambahkan. |
| 3. EmailOtpResource hanya-lihat | Selesai | Page create/edit dihapus, `code_hash` tidak ditampilkan, kolom Status ditambahkan, aksi hapus dinonaktifkan, `EmailOtpPolicy` memblokir create/update/delete. |
| 4. Test terpengaruh | Selesai | Create → `404`, akademik → `403`, index admin → `200`, konfigurasi tabel dan status diverifikasi. |

Hasil validasi terakhir: `migrate:fresh --seed --force` sukses; `php artisan test` **21 passed, 115 assertions**; `./vendor/bin/pint --test` **PASS (241 file)**. Perubahan masih di working tree dan **belum di-commit**.

## 11. Ringkasan seluruh pekerjaan sesi ini (23 November 2026)

Selain brief OTP/hashing di atas, sesi ini juga mengerjakan penyesuaian data master tahun ajaran dan kelas. Semua masih berupa perubahan di working tree (belum di-commit).

### 11.1 Konsolidasi field tahun ajaran

| Perubahan | File | Alasan |
|---|---|---|
| Kolom `nama` → `tahun_ajaran` (`varchar(20)`, unik) | `src/database/migrations/2026_11_23_000002_create_tahun_ajaran_table.php` | Mengikuti arahan terbaru: nama field diseragamkan menjadi `tahun_ajaran`. |
| Key seeder `nama` → `tahun_ajaran` | `src/database/seeders/TahunAjaranSeeder.php` | Menyesuaikan skema migration. |
| `recordTitleAttribute`, field form, dan kolom tabel → `tahun_ajaran`; `maxLength(20)` | `src/app/Filament/Admin/Resources/TahunAjaranResource.php` | Menyesuaikan skema migration. |
| `relationship('tahun_ajaran', 'nama')` → `'tahun_ajaran'`; `tahun_ajaran.nama` → `tahun_ajaran.tahun_ajaran` | `src/app/Filament/Admin/Resources/{BiayaSekolah,Kelas,NilaiSemester}Resource.php` | Perbaikan label relasi yang sebelumnya merujuk ke kolom yang tidak ada. |

Catatan: file ERD (XML/PNG) **tidak diubah** dan masih menampilkan baris `nama`; penyimpangan ini disengaja berdasarkan instruksi eksplisit, bukan hasil audit otomatis.

### 11.2 Panel Kelas

| Perubahan | File | Alasan |
|---|---|---|
| Field `tingkat` dari `TextInput` bebas → `Select` dengan opsi **10, 11, 12** (`native(false)`) | `src/app/Filament/Admin/Resources/KelasResource.php` | Batasi tingkat sesuai ketentuan. |
| Validasi unik gabungan `(tahun_ajaran_id, nama_kelas)` dengan `ignoreRecord: true`, pesan "Nama kelas ini sudah terdaftar pada tahun ajaran yang dipilih.", `maxLength(50)` | `src/app/Filament/Admin/Resources/KelasResource.php` | Mencegah `SQLSTATE 23000 Duplicate entry` mentah dari database. |
| Test duplikat ditolak & nama sama di tahun ajaran lain diperbolehkan | `src/tests/Feature/KelasValidationTest.php` **(baru)** | Regression test. |

### 11.3 OTP & password

Rincian ada di bagian 9–10. Ringkasannya: `HASH_DRIVER=argon2id` (`.env`, `.env.example`, `phpunit.xml`), `config/hashing.php` baru, `EmailOtpResource` hanya-lihat tanpa `code_hash`, page create/edit dihapus, `EmailOtpPolicy` memblokir tulis, serta test hashing/smoke/policy. Subtugas batas 3 percobaan OTP **masih tertunda** karena `OtpService.php` dan alur registrasi tidak ada di repo.

### 11.4 Validasi terakhir

- `docker compose exec -T php php artisan migrate:fresh --seed --force` → sukses (semua migrasi + 19 seeder).
- `docker compose exec -T php php artisan test` → **21 passed, 115 assertions**.
- `docker compose exec -T php ./vendor/bin/pint --test` → **PASS, 241 file**.
- Pengecekan panel: `/admin/email-otps` → 200, tombol "New email otp" dan kolom `code_hash` tidak ada; `/admin/email-otps/create` → 404.

## 12. Migrasi REST API ke FastAPI + PostgreSQL (23 November 2026)

Atas keputusan pemilik proyek, REST API untuk mobile dipindahkan dari controller Laravel ke layanan **FastAPI** tanpa mengubah struktur kode Laravel/Filament. Seluruh aplikasi juga dipindahkan dari MariaDB ke **PostgreSQL 16**.

### 12.1 Infrastruktur

| Komponen | Perubahan |
|---|---|
| `docker-compose.yml` | Service `db` menjadi `postgres:16-alpine` (volume `pgdata`, port host `13306` → `5432`); tambah service `fastapi` (build `./fastapi`, port internal `8000`); `nginx` menunggu `fastapi`. |
| `nginx/default.conf` | `location /api/` di-proxy ke `http://fastapi:8000/api/`; `/` tetap ke Laravel. |
| `php/docker-entrypoint.sh` | Template `.env` yang ditulis ulang saat container start diubah ke `DB_CONNECTION=pgsql`, `DB_PORT=5432`, user/database `${PROJECT_NAME}`, dan `HASH_DRIVER=argon2id`. Tanpa ini container PHP akan menimpa `.env` kembali ke MariaDB. |
| `src/.env`, `src/.env.example` | `DB_CONNECTION=pgsql`, host `db`, port `5432`, user/database `scholanexa`, plus `HASH_DRIVER=argon2id`. |
| `fastapi/` | Layanan baru: `Dockerfile`, `requirements.txt`, `app/` (config, database, models, schemas, security, serializers, pagination, api, main). |

Perintah: `docker compose up -d --build`, lalu migrasi/seed dijalankan otomatis oleh entrypoint PHP (`project:init`), atau manual `php artisan migrate:fresh --seed --force`.

### 12.2 Endpoint

Seluruh **39 route** Laravel di `src/routes/api.php` tersedia di FastAPI dengan path dan method yang sama (termasuk `absensi/bulk`). Tambahan endpoint autentikasi:

| Method | Path | Keterangan |
|---|---|---|
| POST | `/api/auth/login` | Body `email`, `password`; mengembalikan `access_token` (JWT), `token_type`, `expires_in`, `user`. |
| GET | `/api/auth/me` | Profil user dari Bearer token. |
| POST | `/api/auth/logout` | Stateless; hanya konfirmasi. |
| GET | `/api/health` | Health check. |
| GET | `/api/docs` | Dokumentasi OpenAPI (Swagger UI). |

### 12.3 Autentikasi & otorisasi

- Login memverifikasi password **Argon2id** dari tabel `users` (hash Laravel kompatibel dengan `argon2-cffi`).
- Token **JWT HS256**, secret dari `JWT_SECRET` (default development), berlaku 120 menit.
- Role mengikuti middleware Laravel:
  - `admin`, `akademik`, `guru`: materi, tugas, pengumpulan-tugas, bank-soal, nilai-semester, absensi.
  - `admin`, `akademik`: tagihan, pembayaran, pengaturan-website.
- Respons error memakai format Laravel: `401` untuk token tidak valid, `403` untuk role tidak sesuai, `404` untuk data tidak ditemukan, `422` untuk validasi dengan `errors`.

### 12.4 Daftar file baru/berubah

**File baru**

| File | Isi |
|---|---|
| `fastapi/Dockerfile` | Image `python:3.12-slim`, install `requirements.txt`, jalankan `uvicorn app.main:app` di port `8000`. |
| `fastapi/requirements.txt` | `fastapi`, `uvicorn[standard]`, `sqlalchemy[asyncio]`, `asyncpg`, `pydantic-settings`, `argon2-cffi`, `PyJWT`, `python-multipart`. |
| `fastapi/.dockerignore`, `fastapi/.gitignore` | Pengecualian `__pycache__`, `.venv`, `.env`. |
| `fastapi/app/__init__.py` | Penanda package. |
| `fastapi/app/config.py` | Pembacaan env (`DATABASE_URL`, `JWT_SECRET`, `JWT_EXPIRE_MINUTES`, `APP_NAME`). |
| `fastapi/app/database.py` | Engine async SQLAlchemy + dependency `get_db`. |
| `fastapi/app/models.py` | Model SQLAlchemy untuk 19 tabel: `users`, `tahun_ajaran`, `mata_pelajaran`, `kelas`, `siswa`, `guru`, `orang_tua`, `guru_mata_pelajaran`, `jadwal`, `materi`, `tugas`, `pengumpulan_tugas`, `bank_soal`, `nilai_semester`, `nilai_semester_riwayat`, `absensi`, `biaya_sekolah`, `tagihan`, `transaksi_pembayaran`, `pengaturan_website`. Relasi memakai `lazy="raise"` sehingga endpoint wajib eager-load. |
| `fastapi/app/schemas.py` | Skema Pydantic request: `LoginIn`, `MateriIn`, `TugasIn`, `PengumpulanTugasIn`, `BankSoalIn`, `NilaiSemesterIn`, `AbsensiIn`, `AbsensiBulkIn`, `TagihanStoreIn`, `TagihanUpdateIn`, `PembayaranIn`, `PengaturanWebsiteIn`. |
| `fastapi/app/security.py` | Verifikasi Argon2id (`argon2.PasswordHasher`), pembuatan JWT HS256 (UTC `exp`/`iat`), dependency `CurrentUser` dan `require_roles`. |
| `fastapi/app/serializers.py` | Serializer respons menyerupai Eloquent, termasuk key relasi camelCase (`pengumpulanTugas`, `dinilaiOleh`, `transaksiPembayaran`, `dioverrideOleh`) dan flag untuk menghindari akses relasi yang belum di-load. |
| `fastapi/app/pagination.py` | Pagination menyerupai Laravel (`current_page`, `data`, `links`, `per_page`, `total`, dst.). |
| `fastapi/app/errors.py` | `ApiError`, helper `not_found`/`validation_error`. |
| `fastapi/app/utils.py` | Helper waktu lokal (`Asia/Jakarta`) & format ISO-8601. |
| `fastapi/app/api.py` | Seluruh endpoint: auth, materi, tugas, pengumpulan-tugas, bank-soal, nilai-semester (+ riwayat), absensi (+ bulk), tagihan (+ generate biaya), pembayaran, pengaturan-website. |
| `fastapi/app/main.py` | Inisialisasi FastAPI, docs di `/api/docs`, exception handler `ApiError`/`RequestValidationError`, health check. |

**File diubah**

| File | Perubahan |
|---|---|
| `docker-compose.yml` | `db` → `postgres:16-alpine`, volume `pgdata`, port `13306:5432`; service `fastapi`; nginx `depends_on` fastapi. |
| `nginx/default.conf` | `location /api/` diproxy ke `http://fastapi:8000/api/`. |
| `php/docker-entrypoint.sh` | Template `.env` → pgsql/5432 + `HASH_DRIVER=argon2id` (`DB_PORT` default 5432). |
| `src/.env` | Koneksi aktif pgsql (`db:5432`, db/user `scholanexa`). |
| `src/.env.example` | Contoh konfigurasi pgsql. |
| `ERD/CATATAN-ALIGNMENT.md` | Dokumen ini (bagian 12). |

Catatan: `src/.env` bersifat gitignored, jadi tidak muncul di `git status`, tetapi ikut berubah secara lokal.

### 12.5 Hasil validasi akhir

| Validasi | Hasil |
|---|---|
| `docker compose up -d --build` | Semua container `Up`; Postgres `healthy`; FastAPI startup complete. |
| `php artisan migrate:fresh --seed --force` (PostgreSQL) | Sukses — seluruh migration & seeder berjalan. |
| Smoke test endpoint via `https://scholanexa.test/api/*` | **34/34 lulus**: login (benar/salah), role 401/403, CRUD materi/tugas/bank-soal/nilai/absensi/pengumpulan, bulk absensi, generate tagihan, pembayaran, pengaturan, validasi 422, 404. |
| `php artisan test` | **21 passed, 115 assertions**. |
| `./vendor/bin/pint --test` | **PASS (241 file)**. |
| Panel Filament `/admin/login` | **200** (tidak terganggu). |
| Dokumentasi API `/api/docs` | **200**. |

### 12.6 Catatan penting

- Database development di-reset oleh `project:init` setiap container PHP start (perilaku lama). Jangan dipakai di produksi.
- Skema tabel tetap dibuat oleh migration Laravel; FastAPI hanya membaca/menulis lewat SQLAlchemy. Tidak ada duplikasi migration.
- Test Laravel (`phpunit.xml`) masih memakai SQLite in-memory; migrasi ke PostgreSQL divalidasi lewat `migrate:fresh --seed --force` pada database development.
- Respons FastAPI meniru bentuk pagination Laravel (`current_page`, `data`, `links`, `per_page`, `total`, dst.) agar klien mobile yang sudah ada tetap kompatibel.
- `PUT` dan `PATCH` didaftarkan terpisah di FastAPI (Laravel menggabungkannya menjadi satu entri route), sehingga jumlah entri OpenAPI lebih banyak dari 39 meskipun path-nya identik.
- Semua perubahan pada sesi ini **belum di-commit**.

