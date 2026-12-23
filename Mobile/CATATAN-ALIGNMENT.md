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

1. Alur registrasi: email + password → password di-hash dengan **Argon2id** → sistem membuat OTP 4 digit, menyimpan **hash-nya**, mengirim ke email → user punya **5 menit** dan **maksimal 3 percobaan**.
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

## 13. Alignment Aplikasi Mobile (`Mobile/`), Batasan APK, & Penyelesaian Landingpage (7 Desember 2026)

Bagian ini merangkum audit progres `Mobile/`, penetapan batasan ukuran build APK, dan penyelesaian fitur Landingpage (Google Sign-In & Reset Password) di sisi Flutter.

### 13.1 Audit Progres Aplikasi Mobile

Berdasarkan `Mobile/lib/` (72 file `.dart`, 10.967 baris), `Mobile/test/` (10 file `.dart`, 2.039 baris), `Docs/PRD_Final.pdf`, `Docs/Mockup/` (44 layar), dan `Mobile/README.md`:

- **Cakupan Tahap 0–6 (`README.md`):** **~96%** (Fondasi 100%, Landingpage ~95%, Router & Shell Siswa 100%, Beranda & Ringkasan ~90%, Jadwal 100%, Belajar Materi & Tugas ~95%).
- **Keseluruhan Aplikasi Mobile (3 Role lengkap):** **~40%**
  - **Siswa:** ~60% (Tab Nilai, Absensi, Bank Soal, Ganti Email, dan SPP masih placeholder).
  - **Guru:** 0% (masih `RoleHomePlaceholder`).
  - **Orang Tua:** 0% (masih `RoleHomePlaceholder`).

### 13.2 Batasan Ukuran Build APK Release

- Dibuat dokumen [Batasan.md](Batasan.md) di root `Mobile/`.
- **Hard Limit APK Release:** maksimal **200 MB** per file `.apk` (referensi ukuran optimal: 18–28 MB untuk `--split-per-abi`, 45–65 MB untuk universal APK; `app-debug.apk` sebelumnya 155 MB karena mode debug).
- Agent wajib selalu build mode `--release`, memeriksa ukuran output di `build/app/outputs/flutter-apk/*.apk`, serta dilarang memasukkan `Docs/`, mockup, PDF, atau aset media tidak terkompresi ke `assets:` di [pubspec.yaml](pubspec.yaml).

### 13.3 Perubahan Landingpage (Google Sign-In & Lupa Kata Sandi)

| Komponen | File | Perubahan |
|---|---|---|
| Dependency & Config | `Mobile/pubspec.yaml`, `Mobile/lib/core/config/app_config.dart` | Tambah `google_sign_in: ^6.2.2` dan `AppConfig.googleServerClientId` (`--dart-define=GOOGLE_SERVER_CLIENT_ID=...`). |
| Google Auth Client | `Mobile/lib/Landingpage/data/google_auth_client.dart` **(baru)** | Abstraksi `GoogleAuthClient` dan implementasi `PluginGoogleAuthClient` (mengambil `idToken` Google). |
| Repository & State | `Mobile/lib/Landingpage/data/auth_repository.dart`, `Mobile/lib/Landingpage/state/auth_controller.dart`, `Mobile/lib/Landingpage/state/providers.dart` | Tambah `loginWithGoogle` (`POST /api/auth/google`, dibatasi hanya `siswa` & `orang_tua`), `requestPasswordReset` (`POST /api/auth/forgot-password`), `resetPassword` (`POST /api/auth/reset-password`), serta `signOut()` Google saat logout. |
| UI Login | `Mobile/lib/Landingpage/login_page.dart` | Tambah tombol **Masuk dengan Google** dan bottom sheet pelengkap **Role (Siswa/Orang Tua) + NIS** bila akun Google belum terhubung. |
| UI Lupa Kata Sandi | `Mobile/lib/Landingpage/forgot_password_page.dart`, `Mobile/lib/Landingpage/widgets/auth_scaffold.dart` | Ganti placeholder menjadi alur 2 tahap: kirim kode reset ke email (cooldown 60 detik) → **Atur Kata Sandi Baru** (indikator *Syarat Keamanan Terpenuhi* sesuai mockup) + `onBack` opsional di `AuthScaffold`. |
| Pengujian | `Mobile/test/helpers/fake_auth.dart`, `Mobile/test/Landingpage/auth_google_reset_test.dart` **(baru)** | Tambah `FakeGoogleAuthClient`, pembaruan `FakeAuthRepository`, dan unit/widget test untuk Google Sign-In serta Reset Password. |

### 13.4 Alignment Backend & Verifikasi yang Diperlukan

1. **Sinkronisasi Backend FastAPI:** Folder `Backend/` berstatus terhapus di working tree lokal saat sesi ini berlangsung, sehingga 3 endpoint berikut perlu dipastikan tersedia di `Backend/fastapi/app/api.py`:
   - `POST /api/auth/google` — menerima `{"id_token": "...", "role": "siswa|orang_tua" (opsional), "nis": "..." (opsional)}`; validasi hanya untuk `siswa` dan `orang_tua`; mengembalikan format `AuthSession`.
   - `POST /api/auth/forgot-password` — menerima `{"email": "..."}` dan mengirim kode reset ke email.
   - `POST /api/auth/reset-password` — menerima `{"email": "...", "code": "...", "password": "...", "password_confirmation": "..."}` dan memperbarui password (Argon2id).
2. **Konfigurasi OAuth Google:** Pasang `google-services.json` di `Mobile/android/app/` dan/atau jalankan build dengan `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
3. **Verifikasi Lokal Mobile:** Karena Flutter SDK tidak tersedia di container sesi ini, jalankan di mesin development:
   ```bash
   cd Mobile
   flutter pub get
   flutter analyze
   flutter test
   flutter build apk --release
   ls -lh build/app/outputs/flutter-apk/*.apk
   ```

## 14. Penyelesaian Tab Nilai Siswa & Audit Kebersihan `Mobile/` (7 Desember 2026)

Bagian ini mencatat penyelesaian **Tab Nilai Siswa**, perbaikan error kompilasi/test, serta hasil audit folder di `Mobile/`.

### 14.1 Implementasi Tab Nilai Siswa

| Komponen | File | Perubahan |
|---|---|---|
| Model Nilai | `Mobile/lib/Siswa/models/nilai_semester_item.dart` | Menambahkan field opsional `tahunAjaran`, `guru`, serta helper `labelSemester`, `isLulus`, dan `isTidakLulus`. |
| Halaman Tab Nilai | `Mobile/lib/Siswa/nilai/nilai_page.dart` **(baru, 704 baris)** | Mengimplementasikan 3 sub-tab sesuai mockup: **Semester** (dropdown semester, kartu nilai, status Lulus/Belum Lulus, dan kotak Catatan Guru), **Tugas** (tugas yang sudah dinilai dari `tugasListProvider`, klik menuju `TugasDetailPage`), dan **Riwayat** (grafik garis `_TrendChartPainter` + rekap rata-rata tiap semester). |
| Shell Siswa | `Mobile/lib/Siswa/home_page.dart` | Mengganti `SiswaTabPlaceholder` pada tab ke-4 dengan `NilaiSiswaPage()`. |
| Pengujian | `Mobile/test/Siswa/nilai_page_test.dart` **(baru)** | Menambahkan widget test untuk sub-tab Semester, Tugas, Riwayat, serta empty state dengan `AppTheme.light` dan `GlobalMaterialLocalizations.delegates` (`id_ID`). |

### 14.2 Audit Kebersihan Folder `Mobile/`

- **`lib/Siswa/data/` & `lib/Siswa/models/`:** Tetap dipertahankan terpisah per layer di `Siswa/` karena dipakai lintas halaman (mis. `nilai_repository.dart` dipakai Beranda & Tab Nilai; `belajar_repository.dart` dipakai Tab Belajar & Tab Nilai).
- **File tidak terpakai (0 referensi aktif):**
  - `Mobile/lib/Siswa/widgets/siswa_tab_placeholder.dart` (tidak lagi dipakai setelah Tab Nilai diganti `NilaiSiswaPage`).
  - `Mobile/lib/dev/design_preview_page.dart` (halaman preview komponen UI development saja).
  - `Mobile/android/gradle.properties.bak` (backup konfigurasi Gradle).

### 14.3 Update Progres Terbaru

- **Fondasi & Infrastruktur:** ~100% (`test/` kini berisi 12 file pengujian).
- **Landingpage & Autentikasi:** ~95% (menunggu sinkronisasi endpoint backend & konfigurasi OAuth Google).
- **Modul Siswa:** **~75%** (naik dari ~60%; tersisa fitur yang menunggu endpoint/izin backend: Absensi Siswa, Bank Soal Kelas 12, Ganti Email, Status SPP, dan Unduh Lampiran `/api/uploads`).
- **Modul Guru:** 0% (placeholder).
- **Modul Orang Tua:** 0% (placeholder).
- **Total Keseluruhan Aplikasi Mobile (3 Role):** **~43% – 45%** (cakupan Tahap 0–6 + Tab Nilai di sisi Flutter: **~97%**).

## 15. Update Progres per Iterasi (8 Desember 2026)

> Menggantikan angka pada 14.3. Metode: estimasi berbasis item Gantt Chart + verifikasi kode dan endpoint live, bukan earned-value formal.

### 15.1 Ringkasan

| Item | Nilai |
|---|---|
| Progres fitur keseluruhan | **±70%** |
| Posisi kalender Gantt | Minggu **3 dari 22** (±14%) |
| Backend (Laravel + FastAPI) | ±95% |
| Mobile siswa | ±90% |
| Mobile guru | ±70% |
| Mobile orang tua | ±65% |
| Pembayaran Midtrans | ±10% |
| Kesiapan rilis | ±35% |

### 15.2 Progres per Iterasi

| Tahap | % | Sudah selesai | Masih kurang |
|---|---:|---|---|
| Fase 0 — Persiapan & Desain | 100% | Docker/Laravel/Filament/Flutter/Git; ERD + migrasi; 90 mockup + wireframe; BRD/PRD/OpenAPI | Sinkronisasi dokumen |
| Iterasi 1 — Auth, master data, fondasi mobile | 95% | Registrasi/OTP/login/logout; JWT + role; user/role; master data; jadwal + validasi; fondasi Flutter | UAT; Google login setengah jadi |
| Iterasi 2 — Pembelajaran inti | 95% | Materi, tugas, pengumpulan + unggah jawaban, penilaian; nilai semester + riwayat; siswa 5 tab; unduh lampiran + CORS; UI Guru 5 tab; UI Orang Tua 4 tab; widget test Guru/Ortu | UAT manual di HP fisik; integrasi E2E terjadwal |
| Iterasi 3 — Pembayaran Midtrans | 25% | Tagihan, transaksi, override status (REST + Filament) | Integrasi Midtrans, WebView, webhook + signature, sandbox |
| Stabilisasi MVP | 35% | 46 test FastAPI (termasuk E2E alur inti), 23 test Pest, 83 test Flutter | Bug fixing, UAT, rilis MVP |
| Iterasi 4 — Penyempurnaan akademik & UX | 55% | Biaya sekolah, log aktivitas, absensi backend, bank soal backend, beranda siswa, dashboard admin | Lupa sandi (backend), UI Absensi, UI Bank Soal, beranda Guru/Orang Tua, ganti email OTP |
| Iterasi 5 — Konfigurasi & pelaporan | 55% | Pengaturan website (REST + Filament) | Pelaporan & monitoring |
| Rilis & penutupan | 35% | Dokumentasi; APK debug jalan; web release pernah sukses | Signing release, minify/shrink, APK/IPA final, deploy, backup, SMTP produksi, UAT/security |

### 15.3 Verifikasi Live (8 Desember 2026)

| Cek | Hasil |
|---|---|
| Login `siswa1@scholanexa.test` | 200 |
| `GET /api/nilai-semester` (siswa) | 200, 2 data |
| `GET /api/absensi` (siswa) | 200, 1 data |
| `GET /api/tugas`, `/pengumpulan-tugas`, `/materi` | 200 |
| `GET /api/bank-soal` (siswa) | 403 |
| `GET /api/tagihan` (siswa) | 403 (memang untuk orang tua) |
| `POST /api/auth/google` | 404 |
| `POST /api/auth/forgot-password` | 404 |
| `POST /api/auth/reset-password` | 404 |
| `GET /api/uploads/{kategori}/{filename}` | 200 untuk pemilik, 401 tanpa token, 403 bukan hak |
| `OPTIONS /api/materi` (CORS preflight) | 200 + `access-control-allow-origin: *` |
| `GET /api/tahun-ajaran` (guru) | 200, 2 data |
| GraphQL `guruSaya`, `kelasDiampu`, `jadwal` (guru) | 200, 3 kelas + 6 jadwal |
| GraphQL `me.orangTua.anak` (orang tua) | 200, 1 anak (`Andi Pratama`) |
| `GET /api/nilai-semester?siswa_id=` (orang tua) | 200, 2 data |
| Container backend | 5 service sehat |

### 15.4 Temuan Prioritas

| Prioritas | Temuan | Dampak |
|---|---|---|
| P0 | Endpoint Google/forgot/reset belum ada | Tombol di mobile gagal |
| P0 | Google OAuth client belum dikonfigurasi | Login Google tidak bisa jalan |
| P0 | 15 file / +1.011 baris belum di-commit | Risiko kehilangan pekerjaan |
| P0 | Release masih debug signing, tanpa minify/shrink, package `com.example.projek` | Belum layak rilis |
| P1 | UI Guru & Orang Tua sudah nyata, butuh UAT di HP | Mockup belum sepenuhnya dicocokkan |
| P1 | Unduh lampiran + CORS web selesai | Perlu uji buka berkas di HP fisik |
| P1 | Midtrans belum ada | Iterasi 3 tertunda |
| P2 | Pelaporan, Redis rate limit, SMTP produksi, UAT | Belum siap operasional |

### 15.5 Status Pekerjaan Iterasi 2

| Kode | Item | Status | Bukti |
|---|---|---|---|
| A1 | Unduh lampiran `GET /api/uploads/{kategori}/{filename}` | Selesai | `app/uploads.py`, matriks otorisasi di `tests/test_uploads.py` |
| A2 | CORS Flutter web | Selesai | `app/main.py` + `cors_allow_origins`, preflight live 200 |
| A3 | Test backend unduh/unggah/penilaian | Selesai | 46 test FastAPI lulus |
| A4 | Audit data demo guru | Selesai | 3 kelas, 6 materi, 4 tugas, 2 pengumpulan, 16 nilai |
| A5 | Filter nilai/pengumpulan per role | Selesai | Test ortu + regression lulus |
| B2 | Placeholder `file_jawaban` dihapus | Selesai | `belajar_repository.dart` + default `""` di schema |
| B3 | Aksi buka/unduh lampiran siswa | Selesai | `berkas_downloader.dart`, `UnduhLampiranButton` |
| B4 | State tab Nilai | Selesai | loading/empty/error + pull-to-refresh + test |
| C1 | Shell Guru 5 tab | Selesai | `Guru/home_page.dart` + `GuruBottomNav` |
| C2 | Layer data Guru | Selesai | GraphQL `guruSaya`/`kelasDiampu`/`jadwal`/`siswaPerKelas` + REST materi/tugas/pengumpulan/nilai |
| C3 | Beranda Guru | Selesai | sapaan, statistik, jadwal hari ini, tugas terbaru |
| C4 | Jadwal Guru | Selesai | filter hari |
| C5 | Belajar > Materi | Selesai | list, tambah + lampiran, hapus |
| C6 | Belajar > Tugas | Selesai | buat tugas, detail pengumpulan, beri nilai + catatan |
| C7 | Nilai Guru | Selesai | filter kelas/mapel/tahun/semester, input & ubah nilai |
| C8 | Akun Guru | Selesai | identitas, mapel diampu, keluar |
| C9 | Widget test Guru | Sebagian | alur input nilai; alur buat tugas belum |
| D1 | Shell Orang Tua 4 tab | Selesai | `Orangtua/home_page.dart` |
| D2 | Layer data Orang Tua | Selesai | `me.orangTua.anak`, `jadwal(siswaId)`, `nilai-semester?siswa_id=` |
| D3 | Beranda Orang Tua | Selesai | ringkasan anak, jadwal hari ini, nilai terbaru |
| D4 | Tab Anak | Selesai | pilih anak → detail jadwal + nilai |
| D5 | Akun Orang Tua | Selesai | identitas, jumlah anak, keluar |
| D6 | Widget test Orang Tua | Selesai | pilih anak + tampil nilai |
| E1 | Integration test backend | Selesai | `test_alur_pembelajaran_inti_end_to_end`: guru → siswa → guru → siswa → ortu |
| E2 | Validasi statis | Selesai | `flutter analyze` 0 issue; 46 FastAPI; 83 Flutter |
| E3 | Build APK debug | Selesai build | `app-debug.apk` 222 MB; uji manual di HP belum (tidak ada device terhubung) |
| E4 | Dokumentasi | Sebagian | Section 15 + catatan ini diperbarui |

**Catatan sisa Iterasi 2:** uji manual 3 role di HP fisik dan widget test alur buat tugas. Integration test backend end-to-end sudah lulus.


---

## 16. Iterasi 7 — Absensi Guru (9 Desember 2026)

### 16.1 Ringkasan

Absensi kini dapat diisi langsung dari aplikasi Guru, baik lewat tab **Jadwal** maupun kartu jadwal hari ini di **Beranda**. Backend absensi yang sudah ada diperketat agar guru hanya bisa mengelola absensi pada jadwal miliknya.

### 16.2 Perubahan Backend (`Backend/fastapi/app/api.py`)

| Perubahan | Detail |
|---|---|
| Kepemilikan jadwal | `POST /api/absensi/bulk`, `POST/PUT/PATCH /api/absensi`, `GET /api/absensi/{id}`, dan `DELETE /api/absensi/{id}` menolak guru yang bukan pemilik jadwal (403) |
| Filter daftar | `GET /api/absensi` untuk guru otomatis dibatasi pada jadwal miliknya; `jadwal_id` milik guru lain ditolak |
| Keanggotaan kelas | Siswa yang dikirim harus anggota kelas pada jadwal; jika tidak, 422 |
| Anti-duplikat | Siswa yang sama dalam satu kiriman `bulk` ditolak 422; penyimpanan ulang memperbarui baris lama |
| guru_id | Untuk guru, `guru_id` selalu diambil dari jadwal/auth agar tidak bisa dipalsukan |
| Test | `test_absensi_guru_hanya_jadwal_miliknya_dan_idempoten` di `tests/test_rest_mobile.py`; skenario menyimpan `jadwal_a`, `jadwal_a2`, `jadwal_b` |

### 16.3 Perubahan Mobile

| Berkas | Perubahan |
|---|---|
| `Guru/models/guru_models.dart` | `StatusKehadiranGuru`, `AbsensiGuru`, `AbsensiItemGuru` |
| `Guru/data/guru_repository.dart` | `absensi()` dan `simpanAbsensiBulk()`; `ApiClient.postList()` untuk respons daftar |
| `Guru/state/guru_providers.dart` | `absensiGuruProvider` (family jadwal + tanggal) |
| `Guru/absensi/absensi_page.dart` | Pemilih tanggal, peringatan hari tidak cocok, ringkasan hadir/sakit/izin/alpa, “Semua hadir”, catatan opsional, simpan + loading/error |
| `Guru/jadwal/jadwal_page.dart` | Kartu jadwal dapat dibuka → **Isi absensi** |
| `Guru/beranda/beranda_page.dart` | Kartu jadwal hari ini dapat dibuka → **Isi absensi** |
| `test/Guru/guru_absensi_test.dart` | 3 widget test: simpan status + catatan, prefill absensi lama, keadaan kosong |

### 16.4 Status

| Item | Status |
|---|---|
| UI Absensi Guru | Selesai |
| Otorisasi jadwal + anggota kelas | Selesai |
| `flutter analyze` | 0 issue |
| `flutter test` | 86 lulus (3 test absensi baru) |
| Test FastAPI | Ditulis; belum dijalankan karena PostgreSQL/Docker tidak tersedia di environment ini |

### 16.5 Sisa Modul Guru

- Bank Soal (UI + akses siswa kelas 12)
- Ganti email dengan OTP
- Rekap absensi untuk siswa/orang tua (di luar iterasi ini)

---

## 17. Iterasi 8 — Bank Soal (9 Desember 2026)

### 17.1 Ringkasan

Bank Soal kini tersedia untuk Guru (unggah PDF) dan Siswa kelas 12 (lihat + unduh). Siswa kelas 10/11 ditolak sesuai PRD, dan guru hanya dapat mengelola bank soal miliknya.

### 17.2 Perubahan Backend

| Perubahan | Detail |
|---|---|
| Kolom baru | `bank_soal.file_name`; `file_path` dibuat opsional karena soal disimpan dulu baru berkas diunggah |
| Migrasi | `2026_12_09_000001_add_file_name_to_bank_soal_table.php` |
| `GET /api/bank-soal` | Guru otomatis hanya melihat miliknya; siswa hanya kelas 12 dan hanya soal yang punya berkas |
| `POST/PUT/PATCH /api/bank-soal` | Guru tidak bisa memalsukan `guru_id`; admin/akademik tetap bisa memilih guru |
| `POST /api/bank-soal/{id}/upload` | Unggah PDF; guru pemilik atau admin/akademik; selain PDF → 422 |
| `GET/DELETE /api/bank-soal/{id}` | Guru asing → 403; siswa kelas 10/11 → 403 |
| Unduh `/api/uploads/bank-soal/...` | Guru pemilik + siswa kelas 12 boleh; guru lain, siswa kelas 10/11, dan orang tua → 403 |
| Test | `test_bank_soal_guru_pemilik_dan_siswa_kelas_12` di `tests/test_rest_mobile.py` |

### 17.3 Perubahan Mobile

| Berkas | Perubahan |
|---|---|
| `Guru/models/guru_models.dart` | `BankSoalGuru` + `file_name` |
| `Guru/data/guru_repository.dart` | `bankSoal()`, `buatBankSoal()` (buat baris lalu unggah PDF), `hapusBankSoal()` |
| `Guru/state/guru_providers.dart` | `bankSoalGuruProvider` |
| `Guru/belajar/tambah_bank_soal_page.dart` | Form judul, mapel, deskripsi, berkas PDF + validasi |
| `Guru/belajar/belajar_page.dart` | Tab ketiga **Bank Soal**: daftar, status PDF, unduh, hapus, tombol unggah |
| `Siswa/models/bank_soal_item.dart` | Model bank soal siswa |
| `Siswa/data/belajar_repository.dart` | `bankSoal()` lewat REST |
| `Siswa/state/belajar_providers.dart` | `bankSoalSiswaProvider` |
| `Siswa/belajar/bank_soal_page.dart` | Daftar soal + unduh PDF, keadaan kosong, pesan khusus kelas 12 |
| `Siswa/beranda/beranda_page.dart` | Aksi cepat **Bank Soal** membuka halaman baru (bukan lagi placeholder) |
| `test/Siswa/bank_soal_test.dart` | 3 widget test: daftar + unduh, kosong, akses ditolak |

### 17.4 Status

| Item | Status |
|---|---|
| UI bank soal guru (unggah/lihat/hapus) | Selesai |
| Akses bank soal siswa kelas 12 | Selesai |
| Penolakan siswa kelas 10/11 | Selesai (backend 403 + pesan UI) |
| `flutter analyze` | 0 issue |
| `flutter test` | 89 lulus (3 test bank soal baru) |
| Test FastAPI | Ditulis + lolos `py_compile`; belum dijalankan karena PostgreSQL/Docker tidak tersedia |

### 17.5 Sisa Modul Guru

- Ganti email dengan OTP
- Rekap absensi untuk siswa/orang tua
- Bank soal: preview PDF di dalam aplikasi (saat ini unduh lalu buka dengan aplikasi PDF)

---

## 18. Iterasi 9 — Ganti Email dengan OTP (10 Desember 2026)

### 18.1 Ringkasan

Guru dapat mengganti email akun dari tab **Akun**. Alur dua langkah: kirim kode OTP ke email baru, lalu verifikasi kode. Email hanya berubah setelah kode benar; email lama langsung tidak bisa dipakai login.

### 18.2 Perubahan Backend

| Perubahan | Detail |
|---|---|
| `POST /api/auth/change-email/request` | Wajib login. Validasi format email, beda dengan email saat ini, dan belum dipakai akun lain. Mengirim OTP ke email baru dengan `purpose = ganti_email`. |
| `POST /api/auth/change-email/verify` | Wajib login. Validasi 4 digit, kecocokan target email, masa berlaku 5 menit, maksimal 3 percobaan. Sukses → `users.email` diperbarui + `email_verified_at`. |
| Infrastruktur OTP | Memakai HMAC yang sama dengan registrasi, TTL 300 detik, cooldown 60 detik, dan pengirim email yang sama (`konteks` diubah menjadi “perubahan email”). |
| Rate limit | 5 permintaan/menit untuk request dan 10/menit untuk verify per IP. |
| Aktivitas | `permintaan_ganti_email` dan `ganti_email` dicatat dengan email lama/baru. |
| Test | `test_ganti_email_otp_request_verify_dan_validasi`; `test_openapi` memuat dua path baru. |

### 18.3 Perubahan Mobile

| Berkas | Perubahan |
|---|---|
| `Landingpage/data/auth_repository.dart` | `requestEmailChange()` dan `verifyEmailChange()` |
| `Landingpage/state/auth_controller.dart` | Delegasi request + update state sesi setelah verifikasi (profil dilengkapi ulang bila perlu) |
| `Landingpage/change_email_page.dart` | Halaman dua langkah: email baru → kode OTP, validasi, error server, kirim ulang dengan hitungan 60 detik |
| `Guru/akun/akun_page.dart` | Baris **Ganti Email** membuka halaman baru (bukan placeholder) |
| `test/helpers/fake_auth.dart` | Dukungan palsu untuk request/verify ganti email |
| `test/Guru/ganti_email_test.dart` | 4 widget test: alur sukses, email sama ditolak, error email terpakai, navigasi dari tab Akun |

### 18.4 Status

| Item | Status |
|---|---|
| UI ganti email + OTP Guru | Selesai |
| Validasi email baru (format, sama, duplikat) | Selesai (backend + mobile) |
| Cooldown kirim ulang + batas percobaan | Selesai |
| `flutter analyze` | 0 issue |
| `flutter test` | 93 lulus (4 test ganti email baru) |
| Test FastAPI | Ditulis + lolos `py_compile`; belum dijalankan karena PostgreSQL/Docker tidak tersedia |

### 18.5 Sisa Modul Guru

- Status kelulusan siswa
- Ubah/hapus Tugas dan ubah Materi
- Ubah Bank Soal
- Daftar siswa per kelas
- Rekap absensi untuk siswa/orang tua
- Preview PDF bank soal di dalam aplikasi

---

## 19. Iterasi 10 — Status Kelulusan & Daftar Siswa (10 Desember 2026)

### 19.1 Ringkasan

Dua gap modul Guru diselesaikan: **status kelulusan** pada input/ubah nilai semester dan halaman **daftar siswa per kelas** dengan pencarian. Keduanya memakai data dan endpoint backend yang sudah tersedia, sehingga tidak ada migrasi baru.

### 19.2 Status Kelulusan

| Berkas | Perubahan |
|---|---|
| `Guru/models/guru_models.dart` | Enum `StatusKelulusanGuru` (`belum`, `lulus`, `tidak_lulus`) + getter `NilaiGuru.statusKelulusan` |
| `Guru/data/guru_repository.dart` | `simpanNilai()` dan `ubahNilai()` menerima `statusLulus` dan mengirim `status_lulus` ke REST (null = belum ditentukan) |
| `Guru/nilai/nilai_page.dart` | Dialog nilai menampilkan dropdown **Status kelulusan**; kartu siswa menampilkan badge Lulus/Belum Lulus; status awal terisi saat mengubah nilai |
| `test/Guru/guru_nilai_test.dart` | Fake repository menyimpan `statusLulus`; test memilih **Belum Lulus** dan memastikan nilai terkirim |
| `tests/test_rest_mobile.py` | Alur E2E nilai mengirim `status_lulus = lulus`, memeriksa respons, lalu mengosongkannya lewat PATCH |

Backend memang sudah memiliki kolom `status_lulus` dan tipe `Literal["lulus", "tidak_lulus"]`; iterasi ini hanya melengkapi UI mobile dan menambah cakupan test REST.

### 19.3 Daftar Siswa per Kelas

| Berkas | Perubahan |
|---|---|
| `Guru/siswa/daftar_siswa_page.dart` | Halaman baru: kartu kelas + jumlah siswa, pencarian nama/NIS, keadaan loading/kosong/error, pull-to-refresh |
| `Guru/jadwal/jadwal_page.dart` | Tombol **Daftar siswa** pada setiap kartu jadwal, membawa kelas + mata pelajaran |
| `test/Guru/daftar_siswa_test.dart` | 2 widget test: tampilan + filter nama/NIS; navigasi dari jadwal ke daftar siswa |

Data diambil dari GraphQL `siswaPerKelas(kelasId:)` yang sudah memvalidasi bahwa guru benar-benar mengajar kelas tersebut (maks. 100 baris per permintaan).

### 19.4 Status

| Item | Status |
|---|---|
| Input/ubah status kelulusan | Selesai |
| Badge Lulus/Tidak Lulus pada kartu nilai | Selesai |
| Halaman daftar siswa + pencarian | Selesai |
| Navigasi dari jadwal | Selesai |
| `flutter analyze` | 0 issue |
| `flutter test` | 95 lulus (2 test daftar siswa + perluasan test nilai) |
| Test FastAPI | 49 fungsi; `py_compile` lolos, belum dijalankan karena PostgreSQL/Docker tidak tersedia |

### 19.5 Sisa Modul Guru

- Ubah/hapus Tugas dan ubah Materi
- Ubah Bank Soal
- Rekap absensi untuk siswa/orang tua
- Preview PDF bank soal di dalam aplikasi

---

## 20. Iterasi 11 — Ubah/Hapus Tugas, Ubah Materi & Bank Soal (10 Desember 2026)

### 20.1 Ringkasan

Aksi **ubah dan hapus** pada modul Belajar Guru dilengkapi memakai endpoint
backend yang sudah tersedia (`PATCH/PUT` dan `DELETE` untuk materi, tugas, dan
bank soal). Tidak ada migrasi baru. Form tambah yang sudah ada diubah agar
mendukung mode ubah dengan data terisi otomatis, termasuk lampiran lama dan
penggantian berkas opsional.

### 20.2 Kontrak Data

| Berkas | Perubahan |
|---|---|
| `Guru/data/guru_repository.dart` | Method baru `ubahMateri()`, `ubahTugas()`, `hapusTugas()`, dan `ubahBankSoal()`; masing-masing memakai `PATCH` dan mengunggah berkas baru bila dipilih |
| `Guru/belajar/tambah_materi_page.dart` | Menerima `MateriGuru? materi`; mode ubah mengisi judul/deskripsi/kelas/mapel, menampilkan lampiran lama, dan memanggil `ubahMateri()` |
| `Guru/belajar/buat_tugas_page.dart` | Menerima `TugasGuru? tugas`; mode ubah mengisi tenggat dan instruksi, mempertahankan lampiran lama, dan memanggil `ubahTugas()` |
| `Guru/belajar/tambah_bank_soal_page.dart` | Menerima `BankSoalGuru? bankSoal`; metadata dapat diubah tanpa mengganti PDF, atau PDF baru diunggah bila dipilih |

### 20.3 Aksi di Daftar & Detail

| Berkas | Perubahan |
|---|---|
| `Guru/belajar/belajar_page.dart` | Menu tiap kartu: **Ubah/Hapus materi**, **Ubah/Hapus tugas**, dan **Ubah/Hapus bank soal**; invalidasi provider terkait setelah aksi |
| `Guru/belajar/detail_tugas_guru_page.dart` | Halaman detail menjadi stateful dan menyediakan menu **Ubah tugas** / **Hapus tugas** pada AppBar; detail dimuat ulang setelah perubahan dan kembali ke daftar setelah hapus |
| `test/Guru/guru_belajar_test.dart` | 5 widget test: ubah materi, hapus materi, ubah tugas, hapus tugas, ubah bank soal tanpa mengganti PDF |
| `test/Guru/guru_nilai_test.dart` | Fake repository disesuaikan dengan method kontrak baru |

### 20.4 Status

| Item | Status |
|---|---|
| Ubah materi + ganti lampiran | Selesai |
| Hapus materi | Selesai (sudah ada, ditambah menu) |
| Ubah tugas + ganti lampiran | Selesai |
| Hapus tugas dari daftar & detail | Selesai |
| Ubah bank soal (metadata/PDF) | Selesai |
| `flutter analyze` | 0 issue |
| `flutter test` | 100 lulus (5 test ubah/hapus baru) |
| Test FastAPI | Endpoint sudah tersedia; belum dijalankan karena PostgreSQL/Docker tidak tersedia |

### 20.5 Sisa Modul Guru

- Rekap absensi untuk siswa/orang tua
- Preview PDF bank soal di dalam aplikasi
- UAT di perangkat fisik

---

## 21. Iterasi 12 — Rekap Absensi Guru & Pratinjau PDF (12 Desember 2026)

### 21.1 Ringkasan

Dua sisa modul Guru diselesaikan: **rekap absensi** per jadwal dan **pratinjau
PDF bank soal di dalam aplikasi**. Keduanya memakai endpoint backend yang sudah
ada (`GET /api/absensi?jadwal_id=...` dan endpoint unduh lampiran), sehingga
tidak ada perubahan skema maupun migrasi baru.

### 21.2 Rekap Absensi

| Berkas | Perubahan |
|---|---|
| `Guru/data/guru_repository.dart` | Method baru `riwayatAbsensi({jadwalId})` memuat semua halaman absensi satu jadwal |
| `Guru/state/guru_providers.dart` | Provider `riwayatAbsensiGuruProvider` per jadwal |
| `Guru/absensi/rekap_absensi_page.dart` | Halaman baru: kartu jadwal, ringkasan hadir/sakit/izin/alpa, pemilih periode bulan, kartu per siswa berisi hitungan status + persentase kehadiran, pull-to-refresh, loading/kosong/gagal |
| `Guru/jadwal/jadwal_page.dart` | Tombol **Rekap** pada setiap kartu jadwal |
| `Guru/absensi/absensi_page.dart` | Aksi **Rekap absensi** pada AppBar halaman isi absensi |
| `test/Guru/guru_rekap_absensi_test.dart` | 3 widget test: hitung rekap + filter bulan, keadaan belum ada absensi, navigasi dari kartu jadwal |

Perhitungan dilakukan di sisi mobile: setiap baris absensi dikelompokkan per
`siswa_id`, lalu dijumlahkan per status. Siswa yang belum memiliki catatan
tetap ditampilkan dengan nilai nol agar rekap tidak terlihat kosong.

### 21.3 Pratinjau PDF

| Berkas | Perubahan |
|---|---|
| `pubspec.yaml` | Dependency `pdfx: 2.8.0` (kompatibel dengan Flutter 3.24.3) |
| `core/files/berkas_pengambil.dart` | Abstraksi `PengambilBerkas` + implementasi `ApiPengambilBerkas` untuk mengambil byte berkas |
| `Landingpage/state/providers.dart` | Provider `pengambilBerkasProvider` |
| `core/files/pratinjau_pdf_page.dart` | Halaman pratinjau: unduh byte, render `PdfViewPinch`, tombol unduh, keadaan loading/gagal, fallback **Buka dengan aplikasi PDF** |
| `Guru/belajar/belajar_page.dart` | Tombol **Pratinjau** pada kartu bank soal; unduh tetap tersedia lewat ikon |
| `Siswa/belajar/bank_soal_page.dart` | Tombol **Pratinjau** untuk bank soal kelas 12; unduh tetap tersedia |
| `test/Guru/guru_pdf_preview_test.dart` | 2 widget test: unduhan sukses menampilkan pratinjau dan galat menampilkan tombol coba lagi |

Renderer PDF dapat diganti lewat parameter `pembuatPratinjau` pada halaman,
sehingga widget test tidak membutuhkan plugin native. Pada platform tanpa
renderer PDF, halaman menampilkan pesan galat dan tombol membuka berkas dengan
aplikasi bawaan perangkat.

### 21.4 Status

| Item | Status |
|---|---|
| Rekap absensi Guru per jadwal | Selesai |
| Filter rekap per bulan | Selesai |
| Navigasi dari jadwal & halaman absensi | Selesai |
| Pratinjau PDF bank soal Guru | Selesai |
| Pratinjau PDF bank soal Siswa kelas 12 | Selesai |
| `flutter analyze` | 0 issue |
| `flutter test` | **105 lulus** (5 test baru: 3 rekap + 2 pratinjau PDF) |
| Build APK debug | Sukses |
| Build APK release `--split-per-abi` | Sukses — 18,3 MB / 20,6 MB / 21,6 MB (di bawah 200 MB) |
| Test FastAPI | Tidak berubah; belum dijalankan karena PostgreSQL/Docker tidak tersedia |

### 21.5 Sisa Pekerjaan

- Rekap absensi untuk **siswa dan orang tua** (Guru sudah selesai)
- UAT di perangkat fisik untuk 3 role
- Endpoint auth Google, lupa sandi, dan reset sandi
- Integrasi pembayaran Midtrans dan halaman Tagihan Orang Tua

---

## 22. Iterasi 13 — Rekap Absensi Siswa & Orang Tua (12 Desember 2026)

### 22.1 Ringkasan

Rekap absensi kini tersedia untuk **siswa** dan **orang tua**, melengkapi rekap
versi Guru pada iterasi sebelumnya. Tampilan ringkasan, filter bulan, rincian
per mata pelajaran, dan riwayat catatan dibuat satu komponen bersama agar
perilakunya konsisten. Endpoint `GET /api/absensi` diperluas untuk role
`orang_tua` dengan pembatasan ke anak yang tertaut aktif.

### 22.2 Komponen Bersama

| Berkas | Perubahan |
|---|---|
| `core/absensi/absensi_item.dart` | Model `AbsensiItem`, enum `StatusKehadiran`, `RekapKehadiran`, `RekapMapel`, serta helper `bulanTersediaAbsensi`/`kunciBulan` |
| `core/absensi/rekap_kehadiran_view.dart` | Widget rekap bersama: ringkasan hadir/sakit/izin/alpa, chip periode, kartu per mata pelajaran, dan riwayat kehadiran |

Data dihitung di sisi mobile dari catatan absensi yang sudah difilter backend.
Siswa tanpa catatan pada periode tertentu tetap melihat ringkasan nol dan pesan
periode kosong.

### 22.3 Modul Siswa

| Berkas | Perubahan |
|---|---|
| `Siswa/data/absensi_repository.dart` | `AbsensiSiswaRepository.riwayat()` membaca seluruh halaman `GET /api/absensi` |
| `Siswa/state/absensi_providers.dart` | Provider repository + `absensiSiswaProvider` |
| `Siswa/absensi/absensi_page.dart` | Halaman **Rekap Absensi** dengan muat ulang, loading, galat, dan pull-to-refresh |
| `Siswa/beranda/beranda_page.dart` | Pintasan **Absensi** membuka halaman rekap |
| `Siswa/akun/akun_page.dart` | Menu **Absensi** membuka halaman rekap |
| `test/Siswa/absensi_siswa_test.dart` | 2 widget test: rekap + rincian mapel + filter bulan, serta keadaan kosong |

### 22.4 Modul Orang Tua

| Berkas | Perubahan |
|---|---|
| `Backend/fastapi/app/api.py` | `GET /api/absensi` mengizinkan role `orang_tua`; tanpa `siswa_id` hanya anak tertaut aktif yang dikembalikan, `siswa_id` anak lain ditolak 403 |
| `Backend/fastapi/tests/test_rest_mobile.py` | Test otorisasi: orang tua hanya melihat absensi anaknya dan tidak bisa meminta `siswa_id` anak lain |
| `Orangtua/data/orangtua_repository.dart` | `absensi(siswaId)` memanggil `GET /api/absensi?siswa_id=...` |
| `Orangtua/state/orangtua_providers.dart` | Provider `absensiAnakProvider` per anak |
| `Orangtua/anak/detail_anak_page.dart` | Tab ketiga **Absensi** memakai komponen rekap bersama |
| `test/Orangtua/ortu_pages_test.dart` | Test detail anak diperluas untuk tab Absensi, ringkasan, dan filter bulan |

### 22.5 Status

| Item | Status |
|---|---|
| Rekap absensi Guru | Selesai (iterasi 12) |
| Rekap absensi Siswa | Selesai |
| Rekap absensi Orang Tua per anak | Selesai |
| Otorisasi backend Orang Tua | Selesai + test ditulis |
| `flutter analyze` | 0 issue |
| `flutter test` | **107 lulus** (2 test absensi siswa baru, test Orang Tua diperluas) |
| `py_compile` backend | Lolos |
| Test FastAPI | Belum dijalankan (PostgreSQL/Docker tidak tersedia) |
| UAT perangkat fisik | Belum dilakukan |

### 22.6 Sisa Pekerjaan

- UAT di perangkat fisik untuk 3 role
- Endpoint auth Google, lupa sandi, dan reset sandi di FastAPI
- Integrasi pembayaran Midtrans dan halaman Tagihan Orang Tua
- Penggantian `applicationId`/package name dan konfigurasi rilis

---

## 23. Iterasi 14 — Penyederhanaan Struktur Folder (12 Desember 2026)

### 23.1 Ringkasan

Struktur `lib/` dirapikan menjadi **core / shared / auth / role** tanpa mengubah
logika aplikasi. Tujuannya memisahkan infrastruktur, komponen lintas role, dan
fitur per role agar lebih mudah dicari. Tidak ada perubahan backend, dependency,
maupun perilaku pengguna.

### 23.2 Pemetaan Folder

| Sebelum | Sesudah |
|---|---|
| `lib/Landingpage/` | `lib/auth/` |
| `lib/Landingpage/*_page.dart` | `lib/auth/pages/*_page.dart` |
| `lib/Siswa/` | `lib/siswa/` |
| `lib/Guru/` | `lib/guru/` |
| `lib/Orangtua/` | `lib/orangtua/` |
| `lib/core/absensi/` | `lib/shared/absensi/` |
| `lib/core/widgets/unduh_lampiran_button.dart` | `lib/shared/widgets/unduh_lampiran_button.dart` |
| `lib/Siswa/models/jadwal_item.dart` | `lib/shared/models/jadwal_item.dart` |
| `lib/Siswa/models/nilai_semester_item.dart` | `lib/shared/models/nilai_semester_item.dart` |
| `lib/Landingpage/models/user_profile.dart` | `lib/shared/models/user_profile.dart` |
| `lib/Landingpage/models/json_value.dart` | `lib/core/utils/json_value.dart` |
| `test/Landingpage/` | `test/auth/` |
| `test/Siswa/` | `test/siswa/` |
| `test/Guru/` | `test/guru/` |
| `test/Orangtua/` | `test/orangtua/` |

### 23.3 Struktur Akhir

```text
lib/
├─ main.dart
├─ app.dart
├─ router/
├─ core/        # config, files, network, storage, theme, utils, widgets
├─ shared/      # absensi, models, widgets lintas role
├─ auth/        # data, models, pages, state, widgets
├─ siswa/       # beranda, jadwal, belajar, nilai, absensi, akun + data/models/state
├─ guru/        # beranda, jadwal, belajar, nilai, absensi, siswa, akun + layer data
├─ orangtua/    # beranda, anak, tagihan, akun + data/models/state
└─ dev/
```

Jumlah folder `lib/` menjadi **53** (sebelumnya 49) karena pemisahan `auth/pages`
dan `shared/`, tetapi batas tanggung jawab tiap folder kini lebih jelas.

Folder `test/` mengikuti penamaan role yang sama (`test/auth`, `test/siswa`,
`test/guru`, `test/orangtua`) agar sejajar dengan `lib/`.

### 23.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` | 0 issue |
| `flutter test` | **107 lulus** (dijalankan ulang setelah folder test dirapikan) |
| `dart format` | Diterapkan pada `lib/` dan `test/` |
| Perubahan logika/backend | Tidak ada |

## 24. Iterasi 15 — Tagihan Orang Tua & Midtrans Snap (14 Desember 2026)

### 24.1 Ringkasan

Tab **Tagihan** milik Orang Tua diisi penuh sesuai mockup: daftar tagihan aktif
multi-anak, pemilihan beberapa tagihan, total pembayaran, rincian biaya, dan
riwayat transaksi. Pembayaran online memakai **Midtrans Snap** yang dibuka di
WebView dalam aplikasi. Tab hanya memakai endpoint yang sudah ada ditambah dua
endpoint pembayaran baru di backend.

### 24.2 Backend

| Endpoint | Peran |
|---|---|
| `GET /api/tagihan` | Sudah ada; membatasi ke anak tertaut aktif |
| `POST /api/pembayaran` | Sudah ada; tetap dipakai admin/backoffice |
| `POST /api/pembayaran/checkout` | **Baru** — buat satu transaksi Snap untuk 1–20 tagihan milik anak tertaut |
| `POST /api/pembayaran/webhook` | **Baru** — verifikasi signature Midtrans lalu perbarui transaksi + tagihan |

- `app/midtrans.py` (baru): `signature_key()`, `verifikasi_signature()`, dan
  `buat_transaksi_snap()` (httpx, Basic auth, sandbox/production).
- `app/config.py`: `midtrans_server_key`, `midtrans_client_key`,
  `midtrans_is_production`, `midtrans_finish_redirect_url`, properti
  `midtrans_enabled`/`midtrans_snap_base_url`.
- Multi-tagihan disimpan sebagai **satu** `TransaksiPembayaran` dengan
  `tagihan_id` tagihan pertama dan daftar `tagihan_ids` di kolom JSON
  `midtrans_response`, jadi tidak perlu migrasi skema.
- `serialize_transaksi` mengekspos `tagihan_ids` dan `snap_redirect_url`.
- `requirements.txt` menambah `httpx==0.28.1`; `.env.example` dan
  `docker-compose.yml` memuat variabel Midtrans.
- Checkout menolak tagihan lunas (validasi) dan anak yang bukan tanggungan
  (403); webhook dengan signature salah mengembalikan 403.
- Tanpa `MIDTRANS_SERVER_KEY`, checkout mengembalikan **503** dengan pesan
  "Pembayaran online belum dikonfigurasi. Hubungi admin sekolah."

### 24.3 Mobile

| Berkas | Isi |
|---|---|
| `lib/orangtua/models/tagihan_item.dart` | `TagihanItem`, `TransaksiPembayaranItem`, `HasilCheckout`, label periode/metode |
| `lib/orangtua/data/orangtua_repository.dart` | `tagihan()` (semua halaman) dan `checkout()` |
| `lib/orangtua/state/orangtua_providers.dart` | `tagihanOrtuProvider` |
| `lib/orangtua/tagihan/tagihan_page.dart` | Sub-tab Tagihan Aktif/Riwayat, checkbox, total, rincian, lanjutkan pembayaran |
| `lib/orangtua/tagihan/pembayaran_midtrans_page.dart` | `PembayaranLauncher` (abstraksi), WebView Snap, progress, tutup saat `/pembayaran/selesai` |
| `lib/orangtua/beranda/beranda_page.dart` | Kartu **Tagihan Sekolah** (total belum dibayar + tombol ke tab Tagihan) |

WebView diabstraksi lewat `pembayaranLauncherProvider` agar widget test tidak
memuat plugin native. Tagihan yang sudah lunas, riwayat kosong, dan kegagalan
jaringan masing-masing punya keadaan tampilan.

### 24.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **112 lulus** (5 test baru di `test/orangtua/tagihan_test.dart`) |
| `py_compile` modul backend | Lolos |
| Test pytest backend | Belum dijalankan (environment tanpa PostgreSQL/Docker) |
| `flutter build apk --release --split-per-abi` | Lolos — `armeabi-v7a` 18,6 MB, `arm64-v8a` 20,9 MB, `x86_64` 22,0 MB |

### 24.5 Catatan Dependency

Upgrade `intl` ke `^0.20.3` sempat dicoba karena `flutter_localizations` versi
Flutter 3.50.3 menuntutnya, tetapi proyek memakai **Flutter 3.24.3** sesuai
dokumentasi. Solusi akhir: `intl` tetap `^0.19.0`, `webview_flutter` dikunci
`4.8.0`, dan seluruh pemeriksaan dijalankan dengan SDK 3.24.3.

---

## 25. Iterasi 16 — Autentikasi Google & Reset Kata Sandi (14 Desember 2026)

### 25.1 Ringkasan

Melengkapi tahap autentikasi dan OTP: login Google, lupa kata sandi, dan reset
kata sandi kini punya endpoint backend yang sesuai kontrak mobile. UI dan
repository mobile sudah tersedia sejak iterasi sebelumnya; perubahan utama ada
di FastAPI agar ketiga alur benar-benar berfungsi.

### 25.2 Backend

| Endpoint | Perilaku |
|---|---|
| `POST /api/auth/google` | Verifikasi ID token Google, login akun lama, atau buat akun siswa/orang tua baru dengan NIS |
| `POST /api/auth/forgot-password` | Kirim OTP `reset_password`; respons selalu generik agar akun tidak bisa ditebak |
| `POST /api/auth/reset-password` | Validasi OTP + kata sandi baru, lalu mencabut seluruh sesi aktif |

- `app/google_auth.py` (baru): verifikasi token lewat
  `https://oauth2.googleapis.com/tokeninfo`, cek `aud` terhadap
  `GOOGLE_CLIENT_IDS`, `email_verified`, lalu kembalikan `GoogleIdentity`.
- `app/config.py`: `google_client_ids` (bisa beberapa ID dipisah koma) dan
  properti `google_client_id_list`. Tanpa konfigurasi, endpoint Google
  mengembalikan **503**.
- `app/auth_register.py`:
  - konstanta `OTP_PURPOSE_RESET = "reset_password"`;
  - `_validate_new_password()`, `_revoke_sessions()`, `_create_google_user()`;
  - OTP reset memakai TTL 300 detik, maksimal 3 percobaan, dan jeda kirim
    60 detik seperti OTP registrasi/ganti email.
- Login Google akun baru mewajibkan `role` (`siswa`/`orang_tua`) dan `nis`.
  Akun lama langsung masuk tanpa `role`/`nis`.
- Akun hasil registrasi OTP yang belum selesai dapat diaktifkan lewat Google
  karena kepemilikan email sudah terbukti; akun yang dinonaktifkan admin tetap
  ditolak **403**.
- `docker-compose.yml` dan `fastapi/.env.example` menambah `GOOGLE_CLIENT_IDS`.

### 25.3 Mobile

- `lib/auth/pages/forgot_password_page.dart`: validasi kode diperketat menjadi
  **4 digit angka** agar selaras dengan backend.
- Alur Google dan lupa sandi yang sudah ada (`login_page.dart`,
  `auth_repository.dart`, `auth_controller.dart`) kini terhubung ke endpoint
  nyata tanpa perubahan kontrak.

### 25.4 Verifikasi

| Item | Status |
|---|---|
| `pytest` backend (Docker, PostgreSQL) | **59 lulus** (7 tes auth baru) |
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **113 lulus** (1 tes validasi kode reset baru) |
| `docker compose ps` | `fastapi`/`db`/`mailpit` healthy |

### 25.5 Konfigurasi Login Google

Isi `GOOGLE_CLIENT_IDS` dengan OAuth Client ID (tipe Web) yang sama dengan
`GOOGLE_SERVER_CLIENT_ID` saat menjalankan aplikasi:

```bash
flutter run --dart-define=API_BASE_URL=https://<ip-lan>:8443 \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<client-id>.apps.googleusercontent.com
```

Tanpa nilai tersebut, tombol **Masuk dengan Google** menampilkan pesan bahwa
login Google belum dikonfigurasi. Login email + OTP tetap berfungsi penuh.

### 25.6 Sisa Pekerjaan Autentikasi

- Uji login Google dan reset sandi langsung di HP fisik dengan akun Google nyata.
- Daftarkan SHA-1/SHA-256 keystore rilis di Google Cloud Console sebelum rilis.

---

## 26. Iterasi 17 — Penyelesaian Modul Siswa (14 Desember 2026)

### 26.1 Ringkasan

Seluruh menu yang masih berupa placeholder di modul Siswa kini berfungsi.
Tab **Akun** membuka Ganti Email, Bank Soal, Bantuan, dan Pengaturan Akun;
kartu **Status SPP** di beranda menampilkan status tagihan bulan berjalan dan
membuka daftar tagihan siswa. Pembayaran tetap dilakukan Orang Tua — siswa
hanya melihat status.

### 26.2 Backend

| Perubahan | Keterangan |
|---|---|
| `app/api.py` | `TAGIHAN_READ_ROLES` menambah role `siswa` untuk `GET /api/tagihan` dan `GET /api/tagihan/{id}` |
| Otorisasi | Siswa hanya menerima tagihan miliknya; `siswa_id` milik siswa lain dan detail tagihan orang lain ditolak **403** |
| `tests/test_rest_mobile.py` | Tes baru `test_siswa_hanya_melihat_tagihannya_sendiri`; ekspektasi lama `/api/tagihan` untuk siswa diperbarui menjadi 200 (daftar kosong) |

Endpoint lain tidak berubah. Role `siswa` tetap tidak boleh membuat atau
mengubah tagihan/pembayaran.

### 26.3 Mobile

| Berkas | Perubahan |
|---|---|
| `lib/siswa/akun/akun_page.dart` | Ganti Email, Bank Soal, Bantuan, dan ikon Pengaturan membuka halaman nyata |
| `lib/siswa/akun/bantuan_page.dart` | **Baru** — pusat bantuan dan pertanyaan umum |
| `lib/siswa/akun/pengaturan_page.dart` | **Baru** — informasi akun, atur ulang kata sandi, dan info aplikasi |
| `lib/siswa/tagihan/tagihan_page.dart` | **Baru** — daftar status tagihan siswa (ringkasan, status, jatuh tempo) |
| `lib/siswa/data/tagihan_repository.dart` | **Baru** — membaca seluruh halaman `GET /api/tagihan` |
| `lib/siswa/state/tagihan_providers.dart` | **Baru** — provider repository dan `tagihanSiswaProvider` |
| `lib/siswa/beranda/beranda_page.dart` | Kartu Status SPP memuat status bulan berjalan dan membuka halaman tagihan |
| `lib/shared/models/tagihan_item.dart` | Dipindah dari `orangtua/models/` agar dipakai bersama Orang Tua dan Siswa |
| `test/siswa/tagihan_siswa_test.dart` | **Baru** — 3 widget test (daftar/status, semua lunas, kosong) |
| `test/widget_test.dart` | Alur akun diperluas: membuka Bantuan dan Ganti Email |

### 26.4 Verifikasi

| Item | Status |
|---|---|
| `pytest` backend (Docker, PostgreSQL) | **60 lulus** |
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **116 lulus** |
| `docker compose ps` | `fastapi`/`db`/`mailpit` healthy; `php`/`nginx` Up |

### 26.5 Sisa Pekerjaan

- UAT modul Siswa di HP fisik (beranda, jadwal, absensi, belajar, nilai, akun, SPP).
- Uji login Google dan reset kata sandi dengan akun nyata.
- Konfigurasi Midtrans sandbox dan uji webhook pembayaran Orang Tua.

---

## 27. Iterasi 18 — Penyelesaian Modul Guru (15 Desember 2026)

### 27.1 Ringkasan

Dua menu terakhir yang masih berupa placeholder di tab **Akun** guru kini
membuka halaman nyata: **Bantuan** dan **Pengaturan Akun**. Seluruh fitur Guru
laimnya (beranda, jadwal, absensi + rekap, belajar/materi/tugas/bank soal,
nilai, daftar siswa, ganti email) sudah ada sejak iterasi 9–12, sehingga modul
Guru dinyatakan selesai. Tidak ada perubahan backend karena kedua halaman hanya
membaca data profil yang sudah tersedia (`GET /api/auth/me` + GraphQL profil).

### 27.2 Mobile

| Berkas | Perubahan |
|---|---|
| `lib/guru/akun/akun_page.dart` | Ikon Pengaturan dan baris Bantuan membuka halaman nyata; helper pesan "akan tersedia" dihapus |
| `lib/guru/akun/bantuan_page.dart` | **Baru** — pusat bantuan guru, kanal bantuan sekolah, dan 5 pertanyaan umum (absensi, tugas, penilaian, materi/bank soal, kelas tidak muncul) |
| `lib/guru/akun/pengaturan_page.dart` | **Baru** — informasi akun (nama, email, NIP, mata pelajaran), atur ulang kata sandi lewat OTP, dan info aplikasi |
| `test/guru/akun_guru_test.dart` | **Baru** — 2 widget test: membuka Bantuan lalu kembali, dan membuka Pengaturan lalu menuju halaman lupa sandi |

### 27.3 Batasan Operasional

`Batasan.md` root mendapat bagian **8. Batasan Operasional — Docker &
Lingkungan Pengembangan**: agent tidak boleh menyalakan/menjalankan ulang
Docker tanpa perintah eksplisit user. Perintah baca-saja (`docker ps`,
`docker compose ps`, `docker compose logs`) dan `exec` pada container yang sudah
aktif tetap diperbolehkan.

### 27.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **118 lulus** (+2 tes akun guru) |
| Backend | Tidak diubah pada iterasi ini |

### 27.5 Sisa Pekerjaan

- UAT modul Guru di HP fisik (absensi, tugas, nilai, bank soal, akun).
- Verifikasi rekap absensi dan status kelulusan dengan data produksi.

---

## 28. Iterasi 19 — Koneksi Aman Midtrans untuk Mobile Orang Tua (15 Desember 2026)

### 28.1 Ringkasan

Integrasi Midtrans dilengkapi agar frontend Orang Tua dapat membayar dengan
aman begitu **server key** diisi admin. Kunci rahasia tidak pernah masuk ke
aplikasi: mobile hanya meminta pembuatan transaksi ke backend, menerima
`snap_redirect_url`, lalu membukanya di WebView. Halaman tagihan kini tahu
apakah pembayaran online aktif dan menonaktifkan tombol bayar bila belum
dikonfigurasi.

### 28.2 Backend

| Perubahan | Keterangan |
|---|---|
| `GET /api/pembayaran/config` | **Baru** — khusus `orang_tua`; mengembalikan `enabled`, `client_key` (publik), `is_production`, dan `finish_redirect_url`; **tidak pernah** mengembalikan server key |
| `POST /api/pembayaran/checkout` | Transaksi `pending` dengan kumpulan tagihan yang sama dipakai ulang (tidak memanggil Midtrans lagi) untuk mencegah pembayaran ganda saat tombol ditekan dua kali |
| `POST /api/pembayaran/webhook` | `gross_amount` notifikasi wajib sama dengan nominal transaksi; notifikasi `settlement` berulang tidak mengubah `paid_at` |
| `.env.example` | Penjelasan server key rahasia vs client key publik, URL webhook, dan efek server key kosong |

### 28.3 Mobile

| Berkas | Perubahan |
|---|---|
| `orangtua/models/orangtua_models.dart` | **Baru** `KonfigurasiPembayaran` (enabled, clientKey, isProduction, finishRedirectUrl) |
| `orangtua/data/orangtua_repository.dart` | Method `konfigurasiPembayaran()` memanggil endpoint config |
| `orangtua/state/orangtua_providers.dart` | Provider `konfigurasiPembayaranProvider` |
| `orangtua/tagihan/tagihan_page.dart` | Pemberitahuan + tombol nonaktif saat pembayaran belum aktif; pesan setelah pembayaran tidak lagi mengklaim "selesai" sebelum webhook; finish URL dan mode sandbox diteruskan ke WebView |
| `orangtua/tagihan/pembayaran_midtrans_page.dart` | Deteksi halaman selesai memakai host+path persis; skema selain http(s) diblokir; keadaan galat + tombol coba lagi; label SANDBOX |
| `test/orangtua/tagihan_test.dart` | 1 widget test (pembayaran nonaktif) + 2 tes helper keamanan URL/skema |

### 28.4 Alur Pembayaran Aman

1. Mobile memuat `GET /api/pembayaran/config` (tanpa kunci rahasia).
2. Bila aktif, mobile memanggil `POST /api/pembayaran/checkout` dengan
   `tagihan_ids` milik anak yang tertaut.
3. Backend memvalidasi kepemilikan tagihan + status `belum`, lalu membuat
   transaksi Snap memakai `MIDTRANS_SERVER_KEY`.
4. Mobile membuka `snap_redirect_url` di WebView. Server key tidak pernah
   dikirim; client key hanya kunci publik.
5. Status akhir ditentukan webhook bertanda tangan SHA512, bukan oleh aplikasi.

### 28.5 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **121 lulus** (+3 tes tagihan/pembayaran Orang Tua) |
| Backend `py_compile` + AST | Lulus |
| `pytest` backend di Docker | **Belum dijalankan** — CLI Docker tidak tersedia di WSL saat sesi ini |

### 28.6 Sisa Pekerjaan Midtrans

- Isi `MIDTRANS_SERVER_KEY`, `MIDTRANS_CLIENT_KEY`, dan `MIDTRANS_IS_PRODUCTION`
  pada `Backend/.env`, lalu jalankan ulang layanan `fastapi` (perintah user).
- Daftarkan URL webhook `https://<domain>/api/pembayaran/webhook` di dashboard
  Midtrans dan uji pembayaran sandbox sampai tagihan berubah `lunas`.

---

## 29. Iterasi 20 — Penyelesaian Modul Orang Tua (15 Desember 2026)

### 29.1 Ringkasan

Tab **Akun** Orang Tua kini selesai dan diselaraskan dengan mockup
`akun_orang_tua`: email di bawah nama, daftar **Anak Terhubung** (bisa dibuka
ke detail anak), **Ganti Email** (OTP), **Bantuan**, dan **Keluar**.
Pengaturan Akun dibuka dari ikon pensil pada avatar. Dengan ini seluruh layar
Orang Tua sudah berfungsi; sisa hanya pengujian pembayaran nyata dan UAT.

### 29.2 Mobile

| Berkas | Perubahan |
|---|---|
| `orangtua/akun/akun_page.dart` | Email di bawah nama, bagian "ANAK TERHUBUNG" + jumlah terdaftar, kartu anak membuka `DetailAnakPage`, ikon pensil membuka Pengaturan, Ganti Email → `GantiEmailPage`, Bantuan → halaman nyata |
| `orangtua/akun/bantuan_page.dart` | **Baru** — kanal bantuan sekolah dan 6 pertanyaan umum (pembayaran, metode, status tertunda, nilai/absensi, penautan anak, ganti email) |
| `orangtua/akun/pengaturan_page.dart` | **Baru** — informasi akun, daftar anak tertaut, atur ulang kata sandi lewat OTP, dan info aplikasi |
| `test/orangtua/akun_ortu_test.dart` | **Baru** — 3 widget test: Bantuan, Pengaturan + reset sandi, kartu anak + Ganti Email |

Tidak ada perubahan backend pada iterasi ini.

### 29.3 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **124 lulus** (+3 tes akun Orang Tua) |
| `pytest` backend | Tidak dijalankan (tidak ada perubahan backend; CLI Docker belum tersedia) |

### 29.4 Sisa Pekerjaan Orang Tua

- UAT di HP fisik: beranda, pemilih anak, detail jadwal/nilai/absensi,
  pembayaran, dan akun.
- Uji pembayaran Midtrans sandbox setelah `MIDTRANS_SERVER_KEY` diisi.

---

## 30. Iterasi 21 — Penegakan Android 13+ (15 Desember 2026)

### 30.1 Ringkasan

Batasan perangkat di `Batasan.md` bagian 5 kini ditegakkan penuh: aplikasi
hanya bisa dipasang dan dijalankan di **HP Android fisik dengan Android 13
(API Level 33) ke atas**. Sebelumnya `minSdk` masih 23 dan runtime hanya
memeriksa `isPhysicalDevice`.

### 30.2 Perubahan

| Berkas | Perubahan |
|---|---|
| `android/app/build.gradle` | `minSdk` **23 → 33**; komentar menjelaskan batasan Android 13 |
| `lib/main.dart` | Memakai helper `perangkatDidukung`; menolak `sdkInt < 33` selain web/desktop/emulator |
| `lib/core/utils/device_support.dart` | **Baru** — fungsi murni `perangkatDidukung(isWeb, platform, isPhysicalDevice, sdkInt)` + konstanta `androidMinSdk = 33` |
| `lib/core/widgets/unsupported_device_page.dart` | Teks menjelaskan syarat Android 13 (API 33)+ |
| `test/core/utils/device_support_test.dart` | **Baru** — 6 unit test: web, desktop/iOS, emulator, API 23–32, API 33, API 34+ |
| `test/core/unsupported_device_page_test.dart` | **Baru** — widget test halaman penolakan pada layar 390x844 |

Tidak ada perubahan backend.

### 30.3 Alasan helper dipisah

Pemeriksaan `device_info_plus` memerlukan plugin native sehingga tidak bisa
dipanggil langsung di widget test. Aturan keputusan dipindah ke fungsi murni
`perangkatDidukung`; `main.dart` hanya bertugas mengambil `isPhysicalDevice`
dan `sdkInt` dari plugin. Dengan begitu aturan Android 13+ tetap dapat diuji
tanpa emulator maupun plugin.

### 30.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **131 lulus** (+7 tes perangkat) |
| `gradle`/build APK | Belum dijalankan pada iterasi ini |
| `pytest` backend | Tidak dijalankan (tidak ada perubahan backend) |

### 30.5 Dampak ke kesiapan rilis

Kepatuhan Android 13+ menaikkan kesiapan rilis dari ±40% menjadi **±50%**
(rincian bobot ada di `progress.md`). Penahan utama berikutnya adalah release
signing/`applicationId`, key produksi (Midtrans & Google OAuth), APK release
yang belum dibangun, `pytest` ulang, dan UAT 3 role di HP fisik.

---

## 31. Iterasi 22 — Reset Data Dummy, 10 Mapel & IP Wi-Fi (15 Desember 2026)

### 31.1 Ringkasan

Database direset dari nol agar akun bisa dicoba dibuat ulang lewat aplikasi.
IP Wi-Fi Windows dicek ulang (**192.168.1.6**) dan sudah sama dengan
`AppConfig.lanHost`; port proxy `8443 → 443` aktif dan API LAN terjangkau.

### 31.2 Perubahan

| Area | Detail |
|---|---|
| Seeder baru | `DataAwalSeeder` (role, tahun ajaran, mapel, kelas, pengaturan website; dua siswa contoh awalnya ikut, lalu dihapus pada Iterasi 25) dan `AdminAwalSeeder` (`admin@scholanexa.test` / `password`, panel web) |
| Mata pelajaran | `MataPelajaranSeeder` kini berisi 10 mapel: Bahasa Indonesia, Bahasa Inggris, Pendidikan Agama, Pendidikan Pancasila, Matematika, Sejarah, PJOK, Informatika, Seni Prakarya, Mulok |
| Seeder demo | Kode `IPA-01`/`IPS-01` diganti `PAI-01`/`SEJ-01` agar `DatabaseSeeder` tetap konsisten bila dipakai lagi |
| Test | `ScholaNexaSeederTest` menyesuaikan jumlah mapel menjadi 10 |
| Data yang dihapus | Seluruh akun demo, guru, orang tua, jadwal, materi, tugas, pengumpulan, nilai, absensi, bank soal, tagihan, transaksi, biaya sekolah |
| Data tersisa | Role/permission, 2 tahun ajaran, kelas `10-A`/`11-A`/`12-A`, 10 mapel, pengaturan website, 1 admin (dua siswa contoh `2026999001`/`2026999002` dihapus pada Iterasi 25) |

Backup sebelum reset: `/tmp/scholanexa-backup-20261215-123630.sql`.

### 31.3 Verifikasi

| Item | Status |
|---|---|
| `pytest` FastAPI | **63 passed** |
| Laravel test | **23 passed (169 assertions)** |
| `flutter analyze` (3.24.3) | 0 issue |
| `flutter test` | **131 passed** |
| Smoke LAN | `/api/docs` 200, `/admin/login` 200, login admin di mobile 403, login demo lama 401 |

### 31.4 Catatan

- `flutter` di PATH adalah versi lain; tetap gunakan
  `/root/flutter-sdks/flutter/bin/flutter` (3.24.3).
- Docker Desktop dinyalakan atas persetujuan user; CLI `docker` masih dipanggil
  lewat `docker.exe`.

---

## 32. Iterasi 23 — Rencana Blackbox/UAT (16 Desember 2026)

### 32.1 Ringkasan

Rencana pengujian blackbox dan UAT tiga role disimpan di
`Docs/Blackbox_Testing_ScholaNexa.md`, disesuaikan dengan kondisi data setelah
reset (akun dibuat ulang dari nol) dan 10 mata pelajaran.

### 32.2 Cakupan

- Prasyarat lingkungan (HP Android 13+ fisik, LAN `192.168.1.6:8443`, Mailpit,
  Midtrans sandbox, Google OAuth opsional).
- Penyiapan akun dari nol: admin → guru (panel) → registrasi siswa/orang tua
  via aplikasi + OTP → jadwal/materi/tugas/tagihan.
- 79 kasus: instalasi/perangkat, auth/OTP, Siswa, Guru, Orang Tua, Midtrans,
  otorisasi keamanan, ketahanan/UX, build & rilis.
- Urutan eksekusi dan exit criteria.
- Catatan risiko TLS: build release tidak menerima sertifikat self-signed LAN;
  UAT LAN memakai build debug atau perlu TLS valid.

### 32.3 Verifikasi

Tidak ada perubahan kode aplikasi/backend. Backend tidak dijalankan ulang pada
iterasi ini (Docker Desktop dalam keadaan mati).

---

## 33. Iterasi 25 — Registrasi Mandiri Siswa/Ortu, Biodata & Google (17 Desember 2026)

### 33.1 Ringkasan

Registrasi mobile kini mengisi seluruh biodata dan langsung tercatat di
database. Siswa boleh mendaftar dengan NIS baru (kelas diisi admin kemudian);
orang tua hanya bisa mendaftar jika NIS anak sudah terdaftar. Dua siswa contoh
dari reset sebelumnya dihapus.

### 33.2 Perubahan Mobile

| Area | Perubahan |
|---|---|
| Form registrasi | Siswa: Nama, NIS, **Alamat**, **Nomor Telepon**, Email, Kata Sandi, Konfirmasi. Orang tua: Nama, NIS Anak, **Nomor Telepon**, Email, Kata Sandi, Konfirmasi. Info "Kelas diisi admin" tampil untuk siswa |
| Validasi & pengiriman | `Validators.address`/`phone`; `AuthRepository`/controller/fake meneruskan `alamat` + `nomor_telepon` ke `POST /api/auth/register` |
| Login Google | `PluginGoogleAuthClient` memeriksa `GOOGLE_SERVER_CLIENT_ID` kosong dan menerjemahkan error plugin/OAuth ke `ApiException`; banner login menampilkan pesan |
| Test | Test registrasi siswa/orang tua/NIS baru dan pesan error Google ditambahkan; total **135 test** lulus, `flutter analyze` 0 issue |

### 33.3 Perubahan Backend Terkait

- Registrasi siswa: NIS baru membuat `siswa` dengan `kelas_id = NULL`; `alamat`
  dan `nomor_telepon` wajib; klaim ulang NIS/email belum terverifikasi
  dibersihkan; NIS terverifikasi ditolak.
- Registrasi orang tua: NIS anak wajib ada (`NIS anak belum terdaftar.`),
  membuat `orang_tua` + relasi `linked_via = 'nis'`.
- Login Google: siswa baru boleh NIS baru; orang tua wajib NIS anak terdaftar;
  relasi `linked_via = 'google'`.
- Skema: `siswa.kelas_id` nullable; constraint `linked_via` menerima `google`;
  migrasi `2026_12_17_000001_...`; `SiswaTanpaAkunSeeder` dan data
  `2026999001`/`2026999002` dihapus.

### 33.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **135 passed** |
| `python3 -m compileall -q app tests` | Sukses |
| `pytest` / Laravel test | Belum dijalankan ulang (Docker tidak aktif) |
| Migrasi DB live | Menunggu stack aktif |

Catatan historis: nilai `131` pada bagian 30–31 dan `135` pada bagian 33
adalah kondisi sebelum Iterasi 26; kondisi terkini **137** (lihat bagian 34).

---

## 34. Iterasi 26 — Pesan Login & Konfigurasi Google dari Backend (17 Desember 2026)

### 34.1 Ringkasan

Menindaklanjuti kendala login Google dan pesan akun belum terdaftar.

### 34.2 Perubahan

| Area | Perubahan |
|---|---|
| Pesan login | Email belum terdaftar menampilkan `Maaf, akun Anda tidak terdaftar.`; password salah tetap `Email atau password salah.` |
| Google client | `PluginGoogleAuthClient` mengambil Web Client ID dari `GET /api/auth/google/config` bila `GOOGLE_SERVER_CLIENT_ID` kosong; tidak perlu build ulang saat ID backend berubah |
| Diagnostik | Error `DEVELOPER_ERROR`/`ApiException: 10` diterjemahkan ke ketidakcocokan package/SHA-1 OAuth Android; konfigurasi server kosong menyebut `GOOGLE_CLIENT_IDS` |
| Test | Test widget pesan email belum terdaftar dan test client config server kosong ditambahkan; total **137 test** lulus, `flutter analyze` 0 issue |

### 34.3 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | 0 issue |
| `flutter test` | **137 passed** |
| `python3 -m compileall -q app tests` | Sukses |
| `pytest` / Laravel test | Belum dijalankan ulang (Docker tidak aktif; 2 tes backend baru belum dieksekusi) |

### 34.4 Konfigurasi Google yang diperlukan

1. Buat OAuth Client ID **Web application** di Google Cloud Console, isi
   `GOOGLE_CLIENT_IDS` di `Backend/.env`, lalu buat ulang container `fastapi`
   (`docker compose up -d fastapi`).
2. Buat OAuth Client ID **Android** dengan package `com.example.projek` dan
   SHA-1 keystore yang digunakan build. `google-services.json` tidak wajib.
3. Cek `curl -sk https://192.168.1.6:8443/api/auth/google/config` harus
   mengembalikan `enabled: true` dan `server_client_id` berisi Web Client ID.
