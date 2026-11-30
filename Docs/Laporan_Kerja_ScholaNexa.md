# LAPORAN KERJA ScholaNexa

**Rekapitulasi pekerjaan pengembangan: Alignment ERD → Laravel, Backend API Mobile, Registrasi/OTP, dan Perbaikan Startup**

| Informasi | Keterangan |
|---|---|
| **Proyek** | ScholaNexa — Sistem Akademik untuk Anak SMA/K |
| **Dokumen** | Laporan Kerja (Development Log) |
| **Periode** | 20 November 2026 – 29 November 2026 |
| **Cakupan** | Laravel (web/panel), FastAPI (API mobile), registrasi/OTP, sesi JWT, Dokumen BRD/PRD/OpenAPI |
| **Dokumen terkait** | `Docs/BRD_Pemob_final.md`, `Docs/PRD_Final.md`, `Docs/openapi.yaml`, `ERD/CATATAN-ALIGNMENT.md` |
| **Pembaruan terakhir** | 29 November 2026 — perbaikan startup FastAPI, healthcheck, registrasi/OTP, sesi JWT, dan validasi menyeluruh |

---

## 1. Ringkasan Eksekutif

Pekerjaan dilakukan dalam tiga fase:

1. **Fase 1 (20 Nov 2026)** — Menyelaraskan seluruh lapisan Laravel (migration, seeder, model, Filament resource, policy, service, REST API, test) dengan kelima diagram ERD. Hasil: 23 tabel domain terverifikasi, 22 Filament resource, 25 policy, 4 service, 9 controller API, 19 seeder, dan seluruh suite test lulus.
2. **Fase 2 (23 Nov 2026)** — Menambahkan backend **FastAPI** untuk aplikasi mobile, memindahkan database dari **MariaDB ke PostgreSQL 16**, mengganti hashing password ke **argon2id**, merapikan route `/api/` lewat nginx, serta menyusun dokumen **BRD**, **PRD**, dan spesifikasi **OpenAPI**.
3. **Fase 3 (28–29 Nov 2026)** — Menambahkan **registrasi publik + verifikasi OTP**, **sesi JWT dengan `jti` dan tabel `api_sessions`**, pencabutan token saat logout, pembatasan role di API mobile, pencatatan log aktivitas, **healthcheck FastAPI**, serta validasi ulang menyeluruh (pytest, Laravel test, Pint, `cek_login.sh`, dan alur registrasi nyata lewat Mailpit).

Secara total, basis kode kini menyediakan dua jalur akses: panel web Filament (Laravel) untuk admin/akademik, dan API REST (FastAPI) untuk kebutuhan mobile siswa/guru/orang tua.

---

## 2. Lini Masa Pekerjaan

| Tanggal | Pekerjaan | Keluaran |
|---|---|---|
| 20 Nov 2026 | Audit ERD vs kode | Daftar selisih migration/seeder/app |
| 20 Nov 2026 | Perbaikan migration & model | `decimal(5,2)`, relasi dua arah, cast |
| 20 Nov 2026 | Seeder master + demo | 19 seeder, 13 akun demo |
| 20 Nov 2026 | Filament resource + policy | 22 resource, 64 halaman, 25 policy |
| 20 Nov 2026 | Service + REST API Laravel | 4 service, 9 controller, route role-gated |
| 20 Nov 2026 | Validasi & catatan ERD | Test lulus, `ERD/CATATAN-ALIGNMENT.md` |
| 23 Nov 2026 | Backend FastAPI | `fastapi/` (auth, akademik, keuangan) |
| 23 Nov 2026 | Migrasi database & hashing | MariaDB → PostgreSQL 16, argon2id |
| 23 Nov 2026 | Routing & konfigurasi | nginx `/api/` → FastAPI, env baru |
| 23 Nov 2026 | Dokumen produk | BRD, PRD, `openapi.yaml` |
| 23 Nov 2026 | Penguatan validasi UI | Unique nama kelas, EmailOtp read-only, test baru |
| 28 Nov 2026 | Audit keamanan akun | Login menolak akun nonaktif; role/status dibaca ulang dari DB setiap request |
| 29 Nov 2026 | Registrasi + OTP | Endpoint register/verify-otp/resend-otp, OTP hash HMAC, Mailpit |
| 29 Nov 2026 | Sesi JWT | Klaim `jti`, tabel `api_sessions`, logout mencabut token |
| 29 Nov 2026 | Perbaikan startup | Endpoint memakai `DbSession`; healthcheck FastAPI; nginx menunggu sehat |
| 29 Nov 2026 | Validasi menyeluruh | pytest 4, Laravel 21, Pint 243 file, cek_login PASS 20/FAIL 0, alur registrasi a–f |

---

## 3. Fase 1 — Alignment ERD → Laravel (20 November 2026)

### 3.1 Acuan

ERD di folder `ERD/` dijadikan **satu-satunya acuan** untuk nama tabel, field, tipe data, PK/FK/UK, dan relasi.

| Diagram | Kondisi file | Catatan |
|---|---|---|
| ERD 1 – Identitas & Data Master | PNG + `.drawio.xml` editabel | XML bisa dibaca langsung |
| ERD 2 – Materi & Tugas | PNG + XML pembungkus PNG | Transkrip manual (model visual) |
| ERD 3 – Nilai Semester | PNG + XML pembungkus PNG | Transkrip manual; label `aksis` ternyata typo |
| ERD 4 – Absensi & Bank Soal | PNG + `.drawio.xml` editabel | XML bisa dibaca langsung |
| ERD 5 – Keuangan & Pengaturan Website | PNG + XML pembungkus PNG | Transkrip manual |

Penyesuaian tambahan yang dipertahankan sebagai hardening (bukan menyimpang dari ERD): timestamp Laravel, index unik, dan aturan FK `ON DELETE`.

### 3.2 Migration & Model

- `pengumpulan_tugas.nilai` dan `nilai_semester.nilai`: `float` → **`decimal(5,2)`**, cast model `decimal:2`. Terverifikasi langsung di database: `decimal(5,2)`.
- Tabel `nilai_semester_riwayat` dipertahankan sebagai **logbook/CCTV perubahan nilai** dengan kolom enum **`aksi`** berisi `dibuat` / `diubah`. Label `aksis` tidak dipakai; kolom `catatan_guru` **tidak** ditambahkan ke tabel riwayat.
- `User`: fillable + cast ditambah `role`, `is_active`, `last_login_at`; `booted()` menyinkronkan role Spatie dari `users.role`; `canAccessPanel()` hanya mengizinkan `admin`, `akademik`, `guru` yang aktif.
- Relasi Eloquent dua arah ditambahkan di **22 model domain** (User, TahunAjaran, MataPelajaran, Kelas, Guru, Siswa, OrangTua, SiswaOrangTua, GuruMataPelajaran, Jadwal, Materi, Tugas, PengumpulanTugas, NilaiSemester, NilaiSemesterRiwayat, Absensi, BankSoal, Tagihan, TransaksiPembayaran, BiayaSekolah, PengaturanWebsite, EmailOtp) dari total 23 model (sisanya `LogAktivitas`).

### 3.3 Seeder

`DatabaseSeeder` memanggil seeder berurutan sesuai dependensi:

`RoleSeeder` → `UserSeeder` → `TahunAjaranSeeder` → `MataPelajaranSeeder` → `KelasSeeder` → `GuruSeeder` → `SiswaSeeder` → `OrangTuaSeeder` → `GuruMataPelajaranSeeder` → `JadwalSeeder` → `BiayaSekolahSeeder` → `TagihanSeeder` → `PengaturanWebsiteSeeder` → `MateriSeeder` → `TugasSeeder` → `PengumpulanTugasSeeder` → `NilaiSemesterSeeder` → `AbsensiSeeder` → `BankSoalSeeder`.

**Role ERD**: `admin`, `akademik`, `guru`, `siswa`, `orang_tua`.

**Akun demo** (password semua: `password`):

| Role | Email |
|---|---|
| admin | `admin@admin.com` |
| akademik | `akademik@scholanexa.test` |
| guru | `guru1@scholanexa.test`, `guru2@scholanexa.test`, `guru3@scholanexa.test` |
| siswa | `siswa1@scholanexa.test` … `siswa6@scholanexa.test` |
| orang_tua | `orangtua1@scholanexa.test`, `orangtua2@scholanexa.test` |

Role `super_admin` pada `config/filament-shield.php` diganti menjadi **`admin`**, sehingga role ERD merangkap super admin Shield.

### 3.4 Filament Resource & Policy

- **22 resource** dengan **64 halaman** (`List`/`Create`/`Edit`), dikelompokkan: Data Master, Akademik, Keuangan, Pengaturan, Sistem, Administration.
- Field mencakup relationship select, enum select, date/datetime/time picker, numeric, textarea, toggle, dan key-value (JSON).
- `NilaiSemesterRiwayatResource` **read-only** (`canCreate`/`canEdit`/`canDelete` = false).
- **25 policy** berbasis role lewat `BasePolicy`: `admin` + `akademik` untuk master/keuangan; `admin` + `akademik` + `guru` untuk modul akademik; `admin` saja untuk User, Role, EmailOtp.
- `shield:generate` pada `project:init` dan `project:update` memakai `--ignore-existing-policies` agar policy role-based tidak tertimpa generator Shield.

### 3.5 Service

| Service | Fungsi |
|---|---|
| `NilaiSemesterService` | Create/update nilai dalam transaksi DB, otomatis menulis `NilaiSemesterRiwayat` (`aksi` = `dibuat`/`diubah`) beserta diff `perubahan`. |
| `TagihanService` | Generate tagihan dari `biaya_sekolah` sesuai tahun ajaran aktif & tingkat kelas; `firstOrCreate` mencegah tagihan ganda. |
| `AbsensiService` | Catat satu baris atau bulk absensi per jadwal + tanggal (`updateOrCreate`). |
| `PembayaranService` | Catat transaksi; status `settlement`/`capture` menandai tagihan `lunas`. |

### 3.6 REST API Laravel

Route memakai middleware `web`, `auth`, dan role Spatie:

- `admin|akademik|guru`: `materi`, `tugas`, `pengumpulan-tugas`, `bank-soal`, `nilai-semester`, `absensi` (termasuk `POST absensi/bulk`).
- `admin|akademik`: `tagihan`, `pembayaran`, `pengaturan-website` (GET/PUT).

Middleware alias `role`, `permission`, `role_or_permission` didaftarkan di `bootstrap/app.php`; guest diarahkan ke `filament.admin.auth.login`.

### 3.7 Hasil Validasi Fase 1

Semua perintah dijalankan di dalam container Docker (`docker compose exec -T php ...`) pada 20 November 2026.

| Perintah | Hasil |
|---|---|
| `docker compose up -d --build` | php, nginx, db sehat |
| `php artisan migrate:fresh --seed --force` | Sukses, 19 seeder jalan |
| `php artisan project:init` | Sukses dari nol (migrate → shield → seed → optimize:clear) |
| `php artisan test` | **16 passed, 95 assertions** |
| `./vendor/bin/pint --test` | **240 files PASS** |
| Cek skema via `tinker` | `decimal(5,2)` untuk kedua kolom `nilai`; distribusi user: admin 1, akademik 1, guru 3, siswa 6, orang_tua 2 |

> Catatan: catatan rinci fase ini juga tersimpan di `ERD/CATATAN-ALIGNMENT.md`.

---

## 4. Fase 2 — Backend API Mobile & Dokumen Produk (23 November 2026)

### 4.1 Stack FastAPI

Folder `fastapi/` (± 2.400 baris Python):

| File | Baris | Peran |
|---|---|---|
| `app/api.py` | 1.149 | Seluruh endpoint (auth, akademik, keuangan) |
| `app/serializers.py` | 400 | Konversi model → dict respons |
| `app/models.py` | 360 | Model SQLAlchemy (19 tabel) |
| `app/pagination.py` | 90 | Paginator bergaya Laravel (`data`, `current_page`, `links`, `total`) |
| `app/schemas.py` | 120 | Skema input Pydantic |
| `app/security.py` | 84 | JWT + Argon2 + `require_roles` |
| `app/main.py` | 67 | Aplikasi, handler error global, registrasi router |
| `app/config.py`, `database.py`, `errors.py`, `utils.py` | — | Konfigurasi, sesi async, error API |

Dependensi: `fastapi 0.115.6`, `uvicorn`, `SQLAlchemy 2.0.36`, `asyncpg`, `pydantic-settings`, `PyJWT`, `argon2-cffi`.

### 4.2 Endpoint & Otorisasi

Tiga router, semuanya berprefix `/api`:

| Router | Prefix | Akses |
|---|---|---|
| `auth_router` | `/api/auth` | Publik (login) + pemilik token |
| `academic_router` | `/api` | `admin`, `akademik`, `guru` |
| `finance_router` | `/api` | `admin`, `akademik` |

Endpoint yang tersedia:

- **Auth**: `POST /api/auth/login`, `GET /api/auth/me`, `POST /api/auth/logout`.
- **Akademik** (CRUD + pagination + eager loading): `materi`, `tugas`, `pengumpulan-tugas`, `bank-soal`, `nilai-semester`, `absensi` (termasuk `POST /api/absensi/bulk`).
- **Keuangan**: `tagihan` (CRUD + generate), `POST /api/pembayaran`, `GET|PUT /api/pengaturan-website`.

Otorisasi memakai dependency `require_roles(...)` yang sama dengan aturan role di Laravel.

> Catatan: tabel di atas menggambarkan kondisi akhir Fase 2. Pada Fase 3 (bagian 5) ditambahkan `POST /api/auth/register`, `POST /api/auth/verify-otp`, dan `POST /api/auth/resend-otp`, serta klaim `jti` + tabel `api_sessions`.

### 4.3 Perubahan Infrastruktur

| Aspek | Sebelum | Sesudah |
|---|---|---|
| Database | `mariadb:10.11`, port 3306 | **`postgres:16-alpine`**, port 5432, volume named `pgdata` |
| Koneksi Laravel | `DB_CONNECTION=mariadb`, user `root` | `DB_CONNECTION=pgsql`, user `scholanexa` |
| Hashing password | bcrypt | **`HASH_DRIVER=argon2id`** (entrypoint, `.env.example`, `phpunit.xml`) |
| Route `/api/` | Ditangani Laravel | **Diproyeksikan nginx ke `fastapi:8000`** |
| Container baru | — | `fastapi` (uvicorn `:8000`, `--reload`), `depends_on: db` |
| JWT | — | `JWT_SECRET`, `JWT_ALGORITHM=HS256`, `JWT_EXPIRE_MINUTES=120` |

Perubahan file: `docker-compose.yml`, `nginx/default.conf`, `php/docker-entrypoint.sh`, `src/.env.example`, `src/.env`, `src/phpunit.xml`.

### 4.4 Dokumen Produk

| File | Isi |
|---|---|
| `Docs/BRD_Pemob_final.md` (27 KB) | Business Requirement Document: konteks, permasalahan, pemangku kepentingan, proses bisnis |
| `Docs/PRD_Final.md` (67 KB) | Product Requirement Document v1.1: fitur per iterasi, kebutuhan fungsional/nonfungsional |
| `Docs/openapi.yaml` (25 KB) | Spesifikasi OpenAPI 3.0.3 untuk API mobile v1 — **34 path** (auth/OTP, profil, jadwal, materi, tugas, nilai, pembayaran + webhook Midtrans, absensi, bank soal, beranda) |

### 4.5 Penguatan Sisi Laravel (23 Nov)

- `KelasResource`: validasi `unique` nama kelas per tahun ajaran dengan pesan "Nama kelas ini sudah terdaftar pada tahun ajaran yang dipilih."
- `EmailOtpResource`: dijadikan **read-only index** (`canCreate`/`canEdit`/`canDelete` = false, halaman create menghasilkan 404), `code_hash` disembunyikan dari tabel, ditambah kolom badge **Status** turunan (`Terpakai` / `Kedaluwarsa` / `Menunggu`).
- Test baru: `KelasValidationTest` (2 test), `PasswordHashingTest` (1 test, memastikan argon2id), plus 2 test EmailOtp di `FilamentResourceSmokeTest`.

Basis test kini berjumlah **21 test case** (20 feature + 1 unit) di 9 file.

---

## 5. Fase 3 — Registrasi/OTP, Sesi JWT, dan Perbaikan Startup (28–29 November 2026)

### 5.1 Perbaikan startup dan infrastruktur

| Masalah | Perbaikan | File |
|---|---|---|
| FastAPI gagal dimuat sehingga seluruh `/api/*` dijawab 502 | Endpoint `register`, `verify-otp`, `resend-otp` memakai `DbSession = Annotated[AsyncSession, Depends(get_db)]`, bukan `AsyncSession` mentah | `fastapi/app/auth_register.py` |
| `docker compose ps` menampilkan "Up" walau API mati | Healthcheck Python `urllib` ke `/api/docs`; nginx menunggu `condition: service_healthy` | `docker-compose.yml` |
| Email OTP belum punya server lokal | Service `mailpit` (UI `:8025`, SMTP `:1025`), env SMTP di service fastapi, `aiosmtplib` | `docker-compose.yml`, `fastapi/requirements.txt` |
| Dependensi test hilang setelah rebuild | `ARG INSTALL_DEV` di Dockerfile; compose dev mengirim `INSTALL_DEV=true` | `fastapi/Dockerfile`, `docker-compose.yml` |
| `cek_login.sh` bisa memberi PASS palsu saat 5xx/body kosong | Berhenti di bagian 1 bila `000`/`>=500`; `expect` menolak PASS bila body kosong | `Docs/cek_login.sh` |

Verifikasi: `python -c "import app.main"` → `IMPORT OK`; `docker compose ps` → `fastapi (healthy)`; log berakhir `Application startup complete.` tanpa `Traceback`; `/api/docs` HTTP 200.

### 5.2 Registrasi dan OTP

Endpoint publik baru (prefix tetap `/api`, bukan `/api/v1`):

- `POST /api/auth/register`
- `POST /api/auth/verify-otp`
- `POST /api/auth/resend-otp`

Aturan yang diterapkan:

- Role publik hanya `siswa` dan `orang_tua`; role lain ditolak 422.
- Password minimal 8 karakter dan harus sama dengan konfirmasi.
- NIS wajib ada di tabel `siswa`; email/NIS milik akun terverifikasi ditolak.
- Pendaftaran lama yang belum selesai (`email_verified_at` NULL dan `is_active` false) dibersihkan lalu boleh didaftarkan ulang.
- User baru `is_active=false`, password argon2id satu kali hash, role kolom `users.role`.
- Siswa: `siswa.user_id` diisi. Orang tua: dibuat `orang_tua` + `siswa_orang_tua` (`status='active'`, `linked_via='nis'`).
- Role Spatie disinkronkan ke `model_has_roles` (guard `web`, `model_type App\Models\User`).
- OTP 6 digit acak (`secrets`), berlaku 5 menit, maksimal 3 percobaan, disimpan sebagai **HMAC-SHA256** (`OTP_SECRET` fallback `JWT_SECRET`), dibandingkan dengan `hmac.compare_digest`.
- Percobaan salah menambah `attempts` dan **di-commit** walau respons 422; percobaan ke-4 ditolak 429 walau kode benar.
- OTP yang sudah dipakai diisi `consumed_at` dan tidak bisa dipakai lagi.
- Resend minimal 60 detik (429 + sisa detik); respons untuk email terdaftar/tidak terdaftar selalu 200 generik.
- Email dikirim ke Mailpit (HTML + teks). Bila pengiriman gagal, registrasi tetap 201 dengan pesan agar kode dikirim ulang.
- Log aktivitas ditulis ke tabel `activity_log` (tabel yang dibaca widget `LatestAccessLogs`); kegagalan log tidak menggagalkan request.

Nilai enum/CHECK yang dipakai sudah diverifikasi di PostgreSQL: `purpose='registrasi'`, `status='active'`, `linked_via='nis'`, `role IN ('admin','akademik','guru','siswa','orang_tua')`.

### 5.3 Token, sesi, logout, dan pembatasan role

- JWT memuat klaim `jti`; setiap login/verify-otp mencatat baris `api_sessions` (`jti`, `expires_at`, `device_name`).
- Dependency pengguna saat ini pada **setiap request**: decode JWT → cari sesi berdasarkan `jti` (harus ada, belum dicabut, belum kedaluwarsa) → muat user dari DB → `is_active` harus true → role diambil dari **DB**, bukan klaim token.
- Token tanpa `jti` ditolak 401. Sesi kedaluwarsa/dicabut ditolak 401.
- `POST /api/auth/logout` mengisi `revoked_at`; token yang sama ke `/me` menjadi 401.
- Login mobile menolak `admin` dan `akademik` (403, "hanya dapat menggunakan panel web").
- `siswa`/`orang_tua` wajib `email_verified_at`; `guru` tidak (akun dibuat Akademik dan langsung aktif).
- Verifikasi email tidak ditemukan memakai hash dummy agar waktu respons seragam.
- Login gagal (email tidak ada, password salah, role web, akun nonaktif, belum verifikasi) dicatat sebagai `login_gagal`.

### 5.4 Data uji registrasi

- `SiswaTanpaAkunSeeder` menambah dua siswa **tanpa akun**: NIS `2026999001` dan `2026999002` (`user_id` NULL).
- `ScholaNexaSeederTest` disesuaikan: jumlah siswa menjadi 8 (6 demo + 2 tanpa akun).
- Setelah validasi, akun uji `*.uji@scholanexa.test` dibersihkan lewat SQL; database kembali berisi 13 akun demo dan 2 siswa tanpa akun.

### 5.5 Hasil validasi Fase 3

| Perintah / skenario | Hasil |
|---|---|
| `docker compose up -d --build` | Semua layanan naik; `fastapi (healthy)` |
| `docker compose exec -T fastapi pytest -q` | **4 passed** |
| `docker compose exec -T php php artisan test` | **21 passed (115 assertions)** |
| `docker compose exec -T php ./vendor/bin/pint --test` | **243 files PASS** |
| `bash Docs/cek_login.sh` | **PASS 20, FAIL 0, INFO 1**, exit 0 |
| Register NIS `2026999001` | 201; OTP masuk Mailpit |
| Cek DB OTP | `code_hash` 64 karakter (bukan kode mentah), `attempts=0`, `expires_at - last_sent_at = 300` detik |
| Verify OTP benar | 200 + token; `is_active=true`, `email_verified_at` terisi; `/me` 200 |
| Kode yang sama dipakai lagi | 422 |
| Kode salah 3× lalu kode benar | 422, 422, 422, lalu **429**; `attempts=3` tersimpan |
| Resend langsung | 429 + sisa detik |
| Resend email tidak dikenal | 200 dengan pesan generik |
| Register role `guru` / password 7 / NIS tidak terdaftar | 422 untuk ketiganya |
| Pendaftaran belum selesai diulang | 201; user lama dibersihkan, tersisa 1 user dan 1 OTP |
| Orang tua | `orang_tua` + `siswa_orang_tua` (`active`, `nis`) + role Spatie `orang_tua` |
| Login sebelum verifikasi | 403 |
| Login admin/akademik di API mobile | 403 |
| Hash password akun baru | berawalan `$argon2id$` |

### 5.6 Sudah dilakukan vs belum dicek

**Sudah dilakukan dan diverifikasi pada 29 Nov 2026:**

1. Perbaikan startup FastAPI (`DbSession`) dan verifikasi `import app.main`.
2. Healthcheck FastAPI + `depends_on: service_healthy` untuk nginx.
3. Mailpit, env SMTP, dan pengiriman email OTP (HTML + teks).
4. Model SQLAlchemy baru: `EmailOtp`, `ApiSession`, `SiswaOrangTua`, `GuruMataPelajaran`, `Role`, `ModelHasRole`, `Activity`.
5. Migration Laravel `create_api_sessions_table`.
6. Seeder dua siswa tanpa akun dan penyesuaian test jumlah siswa.
7. Endpoint register/verify-otp/resend-otp beserta seluruh aturan validasi, hash OTP, batas percobaan, dan resend.
8. Klaim `jti`, tabel `api_sessions`, pencabutan token saat logout, role/status dari DB setiap request.
9. Pembatasan login mobile untuk admin/akademik dan kewajiban verifikasi untuk siswa/orang tua.
10. Log aktivitas `registrasi`, `verifikasi_otp`, `login`, `login_gagal`, `logout`, `kirim_ulang_otp` ke `activity_log`.
11. pytest ringan (4 tes), `conftest.py`, `pytest.ini`, dan pemasangan dependensi test di image dev.
12. Guard `cek_login.sh` untuk 5xx/body kosong; ekspektasi admin ditolak; uji token/logout memakai guru.
13. Validasi menyeluruh: pytest, Laravel test, Pint, `cek_login.sh`, dan alur registrasi nyata a–f.
14. Pembersihan akun uji dan verifikasi database kembali ke 13 akun demo + 2 siswa tanpa akun.

**Belum dicek / belum dikerjakan (jujur, bukan klaim selesai):**

1. **`Docs/openapi.yaml` belum disinkronkan** dengan implementasi nyata. Masih menyebut base URL `/api/v1`, **Laravel Sanctum**, dan envelope `{success,message,data}`; implementasi memakai `/api`, JWT bearer, dan objek data polos.
2. **`Docs/PRD_Final.md` dan `Docs/BRD_Pemob_final.md` belum diperbarui** pada bagian teknologi: masih menyebut **MariaDB/MySQL**, belum menjelaskan FastAPI/JWT/OTP 3 percobaan secara konsisten.
3. **Route REST API Laravel lama belum dihapus/dipindahkan.** Semua route di `src/routes/api.php` (materi, tugas, pengumpulan-tugas, bank-soal, nilai-semester, absensi, tagihan, pembayaran, pengaturan-website) masih tertimpa proxy nginx `/api/` ke FastAPI. `ApiFlowTest` juga masih memanggil `/api/...`.
4. **Endpoint PRD lain belum ada di FastAPI**: forgot/reset password, webhook Midtrans, unduh berkas, dan beranda.
5. **Suite pytest masih ringan (4 tes) dan memakai SQLite in-memory**, bukan PostgreSQL `scholanexa_test`. Belum ada tes otomatis untuk register/verify/resend; alur itu diverifikasi manual lewat curl.
6. **`Docs/cek_login.sh` belum memuat alur registrasi penuh** (register → baca OTP Mailpit → verify → /me). Alur tersebut diuji terpisah, bukan bagian skrip.
7. **Uji tampilan browser belum dilakukan.** Mailpit dan Swagger diperiksa lewat HTTP/curl, bukan membuka UI di browser.
8. **Konsekuensi role admin/akademik**: karena login mobile menolak mereka, `academic_router`/`finance_router` yang mengizinkan admin/akademik tidak bisa dipakai lewat Swagger mobile (tidak ada token). Router tidak diubah; perlu keputusan produk.
9. **Rate limiter masih in-memory per proses** (10/menit login/register/verify, 5/menit resend). Belum cocok untuk multi-worker/multi-replica tanpa Redis.
10. **SMTP eksternal/TLS produksi belum diuji**; yang diuji hanya Mailpit lokal.
11. **`db/data` (data MariaDB lama) masih ada** dan belum dihapus.
12. **Belum ada commit**; seluruh perubahan masih di working tree.

---

## 6. Keputusan Penting

1. **ERD sebagai acuan tunggal** — selisih dengan kode diselesaikan ke arah ERD, bukan sebaliknya.
2. **`aksi` bukan `aksis`** — ERD 3 salah ketik; kolom riwayat tetap `aksi` enum(`dibuat`,`diubah`) tanpa `catatan_guru`.
3. **Riwayat nilai bersifat audit** — tidak bisa dibuat/diedit/dihapus dari panel.
4. **Role ERD = role aplikasi** — Shield `super_admin` diganti `admin` supaya satu istilah untuk satu peran.
5. **Dua jalur akses** — admin/akademik lewat panel Filament; siswa/guru/orang tua lewat API mobile.
6. **Satu database, dua runtime** — Laravel dan FastAPI memakai skema tabel yang sama (PostgreSQL), FastAPI hanya membaca/menulis lewat model SQLAlchemy sendiri.
7. **Keamanan** — argon2id untuk hashing, JWT berdurasi 120 menit untuk API mobile, otorisasi dicek di backend (policy/dependency), bukan hanya disembunyikan di UI.
8. **Zona waktu** — Laravel memakai `APP_TIMEZONE=Asia/Jakarta`; semua penulisan `datetime` FastAPI memakai satu helper `now_local()` (naive WIB) agar konsisten dengan Laravel. Serialisasi respons tetap mengubahnya ke UTC berakhiran `Z` (`iso_datetime`).

---

## 7. Temuan & Selisih yang Perlu Ditindaklanjuti

Tabel ini diperbarui 29 Nov 2026. Kolom **Status** menandai temuan yang sudah tertutup pada Fase 3.

| # | Temuan | Status 29 Nov 2026 | Dampak / saran |
|---|---|---|---|
| 1 | `Docs/openapi.yaml` mendeskripsikan base URL `/api/v1`, autentikasi **Laravel Sanctum**, dan envelope respons `{success, message, data}` — sedangkan implementasi FastAPI memakai `/api/`, **JWT**, dan objek data polos tanpa envelope | **Belum** | Spesifikasi dan implementasi tidak cocok; klien mobile akan salah baca. Samakan salah satu: turunkan spec ke implementasi, atau tambahkan envelope + prefix `v1` di FastAPI |
| 2 | Endpoint di spec yang belum ada di FastAPI: forgot/reset-password, webhook Midtrans, unduh berkas, beranda | **Sebagian** — `register`, `verify-otp`, `resend-otp` sudah ada | Prioritaskan forgot/reset-password dan webhook Midtrans |
| 3 | `nginx` memproxy seluruh `/api/` ke FastAPI, sehingga **route REST API Laravel** (fase 1) tertimpa dan tidak terjangkau lewat domain | **Belum** | Dua implementasi API bersaing pada path yang sama. Tentukan satu pemilik `/api/`: pindahkan Laravel ke prefix lain, atau hapus route Laravel yang duplikat |
| 4 | Model FastAPI belum lengkap (sebelumnya 19 dari 23 tabel) | **Selesai** — `EmailOtp`, `ApiSession`, `SiswaOrangTua`, `GuruMataPelajaran`, `Role`, `ModelHasRole`, `Activity` sudah ditambahkan | Endpoint CRUD untuk tabel tersebut belum semua dibuat |
| 5 | `fastapi/app/config.py` default host `postgres:5432`, padahal service compose bernama `db` | **Selesai** — default sudah `db:5432` | — |
| 6 | FastAPI belum memiliki test | **Selesai (ringan)** — 4 tes: import/OpenAPI + auth SQLite in-memory | Belum ada tes otomatis register/verify/resend dan belum memakai PostgreSQL |
| 7 | Direktori `db/data` (data MariaDB lama) masih ada di mesin lokal (sudah `.gitignore`) | **Belum** — sesuai instruksi tidak dihapus | Hapus setelah dipastikan tidak diperlukan |
| 8 | Docker/WSL tidak tersedia pada sesi sebelumnya | **Selesai** — seluruh validasi Fase 3 dijalankan di Docker | — |
| 9 | Login mobile menolak `admin`/`akademik`, tetapi `academic_router`/`finance_router` mengizinkan role tersebut | **Belum** | Router itu tidak bisa dipakai lewat Swagger mobile karena tidak ada token. Perlu keputusan produk: login API khusus admin, batasi router ke role mobile, atau token internal panel |
| 10 | Rate limiter in-memory per proses (login/register/verify 10/menit, resend 5/menit) | **Belum** | Batas berlaku per proses; multi-worker/multi-replica butuh Redis |
| 11 | SMTP hanya diuji ke Mailpit lokal | **Belum** | Pengiriman SMTP eksternal/TLS produksi belum diverifikasi |
| 12 | `php` entrypoint menjalankan `project:init` (`migrate:fresh --seed`) setiap container start | **Belum** — perilaku lama | Setiap `docker compose up`/restart `php` menghapus data dev, termasuk akun hasil registrasi |
| 13 | `Docs/cek_login.sh` belum memuat alur registrasi penuh | **Belum** | Register → baca OTP Mailpit → verify → `/me` masih diuji terpisah dengan curl |

---

## 8. Status Pekerjaan

- **Fase 1 (ERD → Laravel)**: selesai dan tervalidasi penuh pada 20 Nov 2026 (migrate/seed, `project:init`, test, Pint).
- **Fase 2 (FastAPI + dokumen + PostgreSQL)**: selesai; diverifikasi ulang pada 29 Nov 2026 setelah Docker tersedia.
- **Fase 3 (registrasi/OTP + sesi JWT + perbaikan startup)**: selesai dan tervalidasi pada 29 Nov 2026.
  - `pytest` **4 passed**; `php artisan test` **21 passed (115 assertions)**; Pint **243 files PASS**.
  - `cek_login.sh` **PASS 20, FAIL 0, INFO 1**, exit 0.
  - Alur registrasi nyata a–f lulus (register → OTP Mailpit → verify → token → `/me` → kode dipakai ulang ditolak; 3 salah lalu kode benar → 429; resend 429/200 generik; validasi role/password/NIS).
  - Akun uji sudah dibersihkan; database kembali 13 akun demo + 2 siswa tanpa akun.
- **Belum di-commit**: seluruh perubahan masih berupa working tree (commit terakhir proyek: `ad13002` — Initial commit).
- **Belum tertangani**: temuan berstatus **Belum** pada bagian 7.

---

## 9. Cara Menjalankan & Memvalidasi

> **Peringatan:** entrypoint `php` menjalankan `project:init` (`migrate:fresh --seed`). Setiap `docker compose up` atau restart container `php` **menghapus seluruh data dev**, termasuk akun hasil registrasi. Jangan jalankan bila data dev masih dibutuhkan.

```bash
cd /root/perkuliahan/pemrograman_web/scholanexa

# 1. Jalankan seluruh layanan (php, nginx, db/postgres, fastapi, mailpit)
docker compose up -d --build
docker compose ps   # fastapi harus "(healthy)"

# 2. Validasi sisi Laravel
docker compose exec -T php php artisan test
docker compose exec -T php ./vendor/bin/pint --test

# 3. Validasi FastAPI
docker compose exec -T fastapi python -c "import app.main; print('IMPORT OK')"
docker compose exec -T fastapi pytest -q

# 4. Uji login/token/logout/akun nonaktif lewat HTTPS
bash Docs/cek_login.sh

# 5. Cek skema database (harus decimal(5,2) untuk kolom nilai)
docker compose exec -T db psql -U scholanexa -d scholanexa \
  -c "\d nilai_semester"

# 6. API mobile (docs interaktif)
#    https://localhost/api/docs   (atau https://scholanexa.test/api/docs bila host di-set)
curl -k -X POST https://localhost/api/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"guru1@scholanexa.test","password":"password"}'

# 7. Mailpit (email OTP) — buka http://localhost:8025
#    Alur registrasi manual:
#    POST /api/auth/register  -> ambil OTP di Mailpit -> POST /api/auth/verify-otp
```

---

*Dokumen ini dibuat sebagai rekapitulasi kerja. Rincian alignment per tabel ada di `ERD/CATATAN-ALIGNMENT.md`.*
