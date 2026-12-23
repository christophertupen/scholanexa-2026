# LAPORAN KERJA ScholaNexa

**Rekapitulasi pekerjaan pengembangan: Alignment ERD → Laravel, Backend API Mobile, Registrasi/OTP, Perbaikan Startup, GraphQL Baca/Mutation, Otorisasi REST dan Unggah Berkas, serta Aplikasi Flutter Siswa Tahap 0–6**

| Informasi | Keterangan |
|---|---|
| **Proyek** | ScholaNexa — Sistem Akademik untuk Anak SMA/K |
| **Dokumen** | Laporan Kerja (Development Log) |
| **Periode** | 20 November 2026 – 1 Desember 2026 |
| **Cakupan** | Laravel (web/panel), FastAPI (API mobile), registrasi/OTP, sesi JWT, GraphQL baca + mutation, otorisasi REST mobile, unggah berkas, aplikasi Flutter siswa tahap 0–6, Dokumen BRD/PRD/OpenAPI |
| **Dokumen terkait** | `Docs/BRD_Pemob_final.md`, `Docs/PRD_Final.md`, `Docs/openapi.yaml`, `Docs/schema.graphql`, `Docs/Gantt Chart ScholaNexa.html`, `ERD/CATATAN-ALIGNMENT.md`, `Mobile/README.md` |
| **Pembaruan terakhir** | 17 Desember 2026 — OTP diubah menjadi 4 digit (Iterasi 28 di bagian 18); sebelumnya perbaikan startup Docker (Iterasi 27 di bagian 17), pesan login email belum terdaftar dan konfigurasi Google dari backend (Iterasi 26 di bagian 16) |

---

## 1. Ringkasan Eksekutif

Pekerjaan dilakukan dalam enam fase:

1. **Fase 1 (20 Nov 2026)** — Menyelaraskan seluruh lapisan Laravel (migration, seeder, model, Filament resource, policy, service, REST API, test) dengan kelima diagram ERD. Hasil: 23 tabel domain terverifikasi, 22 Filament resource, 25 policy, 4 service, 9 controller API, 19 seeder, dan seluruh suite test lulus.
2. **Fase 2 (23 Nov 2026)** — Menambahkan backend **FastAPI** untuk aplikasi mobile, memindahkan database dari **MariaDB ke PostgreSQL 16**, mengganti hashing password ke **argon2id**, merapikan route `/api/` lewat nginx, serta menyusun dokumen **BRD**, **PRD**, dan spesifikasi **OpenAPI**.
3. **Fase 3 (28–29 Nov 2026)** — Menambahkan **registrasi publik + verifikasi OTP**, **sesi JWT dengan `jti` dan tabel `api_sessions`**, pencabutan token saat logout, pembatasan role di API mobile, pencatatan log aktivitas, **healthcheck FastAPI**, serta validasi ulang menyeluruh (pytest, Laravel test, Pint, `cek_login.sh`, dan alur registrasi nyata lewat Mailpit).
4. **Fase 4 (30 Nov–1 Des 2026)** — Menambahkan endpoint **GraphQL** `/api/graphql` untuk kebutuhan baca aplikasi mobile: `ping`, `me` per role, `jadwal`, `kelasDiampu`, `siswaPerKelas`, `guruSaya`, `daftarMataPelajaran`, dan `profilSiswa`, dengan otorisasi per resolver, **DataLoader anti-N+1**, batas kedalaman kueri, dan ekspor skema. Persiapan mutation nilai/tugas juga sudah dimulai (baca service Laravel, migration, dan endpoint REST).
5. **Fase 5 (1 Des 2026)** — Menyelesaikan **mutation GraphQL** `simpanNilaiSemester`, `buatTugas`, `ubahTugas`, `hapusTugas`, dan `beriNilaiTugas`; menerapkan **otorisasi per endpoint** agar siswa hanya membaca data kelas/dirinya dan orang tua hanya data anak tertaut; menambahkan **unggah berkas fisik** materi/tugas/jawaban; mengaudit duplikasi API Laravel vs FastAPI serta data MariaDB lama; lalu menyinkronkan `Docs/openapi.yaml` dan `Docs/schema.graphql` dengan implementasi nyata.
6. **Fase 6 (5 Des 2026)** — Membangun **aplikasi Flutter siswa tahap 0–6**: fondasi tema/aset/klien API, autentikasi + sesi, router ber-guard role, shell 5 tab, beranda, jadwal GraphQL, ringkasan tugas/nilai, serta tab **Belajar** (materi, tugas, detail, pemilih berkas, unggah/ganti jawaban, nilai + catatan guru) yang memakai REST FastAPI nyata.

Secara total, basis kode kini menyediakan dua jalur akses: panel web Filament (Laravel) untuk admin/akademik, dan API REST + GraphQL (FastAPI) untuk kebutuhan mobile siswa/guru/orang tua. Sisi mobile baru mencakup alur siswa; shell Guru dan Orangtua masih tahap berikutnya.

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
| 30 Nov 2026 | GraphQL baca + autentikasi | `/api/graphql`, `me` per role, query akademik, DataLoader, tes 30 lulus |
| 1 Des 2026 | Penyesuaian GraphQL | Urutan hari kronologis, `kelas` seragam objek, validasi `siswaId` guru |
| 1 Des 2026 | Mutation GraphQL | `simpanNilaiSemester` (upsert + riwayat), CRUD tugas, `beriNilaiTugas`, tes 8 skenario |
| 1 Des 2026 | Otorisasi REST mobile | Role dicek per endpoint; filter kelas/diri untuk siswa, anak tertaut untuk orang tua |
| 1 Des 2026 | Unggah berkas | `POST .../upload` materi/tugas/jawaban, validasi ekstensi + ukuran 20 MB |
| 1 Des 2026 | Audit duplikasi & sinkronisasi dokumen | Laporan route Laravel vs FastAPI, data MariaDB lama; `openapi.yaml` dan `schema.graphql` diperbarui |
| 1 Des 2026 | Pemetaan Gantt | Progres per item Gantt, posisi iterasi, dan sisa pekerjaan (bagian 9) |
| 5 Des 2026 | Flutter siswa tahap 0–4 | Fondasi, autentikasi/sesi, router guard, shell siswa, beranda, jadwal GraphQL |
| 5 Des 2026 | Flutter siswa tahap 5–6 | Ringkasan tugas/nilai, tab Belajar (materi/tugas, detail, unggah jawaban, nilai + catatan guru) |
| 5 Des 2026 | Verifikasi Flutter | `flutter analyze` 0 issue, 73 test lulus, `flutter build web --release` sukses |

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
- OTP 4 digit acak (`secrets`), berlaku 5 menit, maksimal 3 percobaan, disimpan sebagai **HMAC-SHA256** (`OTP_SECRET` fallback `JWT_SECRET`), dibandingkan dengan `hmac.compare_digest`.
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

## 6. Fase 4 — GraphQL Baca, Autentikasi, dan Persiapan Mutation (30 Nov–1 Des 2026)

### 6.1 Ringkasan

Endpoint GraphQL ditambahkan di **`/api/graphql`** (POST) dan memakai jalur autentikasi yang sama dengan REST (`app/security.py::authenticate_token`). GraphQL hanya untuk role mobile: **`guru`, `siswa`, `orang_tua`**; role `admin`/`akademik` ditolak `FORBIDDEN`. Tanpa login menghasilkan `UNAUTHENTICATED`. GraphiQL dikontrol env `GRAPHQL_IDE` (default `false`) dan kedalaman kueri dibatasi 8.

Error diseragamkan lewat `extensions.code`: `UNAUTHENTICATED`, `FORBIDDEN`, `BAD_USER_INPUT`, tanpa detail internal/stack trace.

### 6.2 Query yang tersedia

| Query | Role | Perilaku |
|---|---|---|
| `ping` | publik | Health check, mengembalikan `"pong"` |
| `me` | semua role mobile | Identitas + profil sesuai role (`siswa`, `guru`, `orangTua`) |
| `jadwal(hari?, siswaId?)` | semua role mobile | Siswa: jadwal kelasnya; guru: jadwal mengajarnya; orang tua: `siswaId` wajib dan harus anak tertaut `active` |
| `kelasDiampu` | guru | Kelas dari jadwal guru + mata pelajaran yang diajar |
| `siswaPerKelas(kelasId, limit=50, offset=0)` | guru | Hanya kelas yang diajar; `limit` dipangkas 1–100; field `id, nis, nama` |
| `guruSaya` | guru | Profil guru + mapel dari `guru_mata_pelajaran` |
| `daftarMataPelajaran` | semua role mobile | Seluruh mata pelajaran |
| `profilSiswa(siswaId)` | semua role mobile | Siswa sendiri, orang tua tertaut, atau guru yang mengajar di kelasnya; `alamat`/`nomorTelepon` hanya untuk siswa itu sendiri |

Relasi `mataPelajaran`, `kelas`, `guru`, dan `orangTua` dimuat lewat **DataLoader** per request. Model SQLAlchemy memakai `relationship(lazy="raise")`, sehingga akses lazy tidak mungkin tanpa sengaja.

### 6.3 Otorisasi per resolver

- **Siswa**: hanya data dan jadwal kelasnya; `profilSiswa` selain dirinya sendiri → `FORBIDDEN`.
- **Orang tua**: `jadwal` tanpa `siswaId` → `BAD_USER_INPUT`; `siswaId` yang bukan anak tertaut `active` → `FORBIDDEN`; field sensitif anak selalu `null`.
- **Guru**: `jadwal` hanya jadwal mengajarnya; `kelasDiampu`, `siswaPerKelas`, `guruSaya` hanya miliknya; `profilSiswa` hanya siswa di kelas yang diajar; `jadwal(siswaId)` memvalidasi siswa berada di kelas yang diajar.
- **Role lain / tanpa login**: `FORBIDDEN` / `UNAUTHENTICATED`.

### 6.4 Anti-N+1

`app/gql/loaders.py` menyediakan DataLoader untuk kelas, guru, mata pelajaran, orang tua per siswa, dan mapel per guru. Hasil ukur tes: **24 baris jadwal → 7 kueri SQL** (batas yang ditulis di tes: 15). Tanpa batching, setiap jadwal akan memicu kueri relasi sendiri.

### 6.5 Penyesuaian lanjutan (1 Des 2026)

1. **Urutan hari kronologis** — `ORDER BY` memakai ekspresi `CASE` (`senin`=1 … `minggu`=7), bukan alfabetis. Diterapkan pada resolver `jadwal` dan jadwal di `profilSiswa`.
2. **Bentuk `kelas` seragam** — semua field `kelas` kini berupa objek `Kelas { id namaKelas tingkat }`: `me.siswa.kelas`, `me.orangTua.anak.kelas`, `profilSiswa.kelas`, `jadwal.kelas`, dan `kelasDiampu.kelas`. Untuk `me`, kelas dimuat lewat DataLoader.
3. **Validasi `siswaId` untuk guru** — bila guru mengisi `siswaId`, siswa harus ada dan berada di kelas yang diajar; selain itu `FORBIDDEN`. Jadwal yang dikembalikan tetap jadwal mengajar guru.

### 6.6 Berkas yang diubah/dibuat

| Berkas | Status | Isi |
|---|---|---|
| `fastapi/app/gql/context.py` | diubah | `GqlContext` + DataLoader per request |
| `fastapi/app/gql/loaders.py` | baru | DataLoader kelas, guru, mapel, orang tua, mapel-per-guru |
| `fastapi/app/gql/errors.py` | baru | Helper error `FORBIDDEN` / `BAD_USER_INPUT` |
| `fastapi/app/gql/permissions.py` | baru | `IsAuthenticated`, `HasRole`, `HasRole.for_roles` |
| `fastapi/app/gql/queries.py` | diubah | Seluruh query akademik + otorisasi |
| `fastapi/app/gql/schema.py` | diubah | Skema + `QueryDepthLimiter(max_depth=8)` |
| `fastapi/app/gql/types/*.py` | diubah/baru | Tipe `User`, `Guru`, `Siswa`, `Kelas`, `Jadwal`, `MataPelajaran`, `OrangTua` |
| `fastapi/app/main.py`, `app/security.py`, `requirements.txt`, `.env.example` | diubah | Fondasi GraphQL (belum di-commit) |
| `fastapi/tests/test_graphql.py` | baru | 8 tes GraphQL dasar |
| `fastapi/tests/test_graphql_queries.py` | baru | 9 tes query akademik + N+1 + limit |
| `Docs/schema.graphql` | baru | Hasil `strawberry export-schema` (112 baris) |

REST, auth, model, tabel, nginx, Laravel, dan tes lama tidak diubah.

### 6.7 Hasil verifikasi Fase 4

| Perintah / skenario | Hasil |
|---|---|
| `docker compose exec -T fastapi pytest -q` | **30 passed** |
| `bash Docs/cek_login.sh` | **PASS 20, FAIL 0, INFO 1**, exit 0 |
| `bash Docs/cek_registrasi.sh` | **PASS 41, FAIL 0, INFO 1**, exit 0 |
| Kueri nyata `guru1` | `me`, `jadwal`, `kelasDiampu`, `siswaPerKelas`, `guruSaya`, `daftarMataPelajaran` berhasil |
| Kueri nyata `siswa1` | `me.siswa.kelas` objek, jadwal urut `senin → jumat`, `profilSiswa` sendiri berhasil |
| Kueri nyata `orangtua1` | `me.orangTua.anak.kelas` objek, `jadwal(siswaId: 1)` berhasil, field sensitif `null` |
| Uji N+1 | **24 jadwal → 7 kueri SQL** (batas tes 15) |
| Ekspor skema | `strawberry export-schema app.gql.schema:schema` → `Docs/schema.graphql` 112 baris |

Catatan lingkungan: CLI `strawberry` membutuhkan paket `typer`, `libcst`, dan `rich`. Ketiganya dipasang sementara **di dalam container** untuk ekspor skema dan **tidak** ditambahkan ke `requirements.txt`.

### 6.8 Kajian awal mutation nilai/tugas (sudah diimplementasikan pada Fase 5)

Bagian ini adalah **temuan persiapan** yang menjadi dasar implementasi. Realisasinya ada di bagian 7.1.

**Aturan bisnis Laravel (`NilaiSemesterService::simpan`)** — satu transaksi DB:

1. Tentukan `isNew` (record baru atau update).
2. Ambil `before` hanya untuk key yang ada di data (record lama), lalu `fill()` dan `save()`.
3. Ambil `after` hanya untuk key yang ada di data.
4. Bandingkan `(string) old !== (string) value`; selisih dicatat sebagai `perubahan[key] = {lama, baru}`.
5. Tulis `NilaiSemesterRiwayat`:
   - record baru: `aksi='dibuat'`, `perubahan={"data":{"lama":null,"baru":after}}`;
   - record lama: `aksi='diubah'`, `perubahan` = diff (atau `[]` bila tidak ada perubahan).
6. `diubah_oleh` = id user pelaku; `created_at` = waktu sekarang.

**Validasi Laravel (`NilaiSemesterController::validated`)**:

- `siswa_id`, `mata_pelajaran_id`, `guru_id`, `kelas_id`, `tahun_ajaran_id` wajib dan harus ada.
- `semester` ∈ `ganjil|genap`; `nilai` numerik 0–100; `catatan_guru` nullable string; `status_lulus` ∈ `lulus|tidak_lulus` atau null.

**Kolom persis dari migration**:

| Tabel | Kolom / constraint |
|---|---|
| `nilai_semester` | `siswa_id`, `mata_pelajaran_id`, `guru_id`, `kelas_id`, `tahun_ajaran_id`, `semester` enum(`ganjil`,`genap`), `nilai` decimal(5,2), `catatan_guru` text nullable, `status_lulus` enum(`lulus`,`tidak_lulus`) nullable, timestamps; **unique** (`siswa_id`,`mata_pelajaran_id`,`semester`,`tahun_ajaran_id`) |
| `nilai_semester_riwayat` | `nilai_semester_id`, `diubah_oleh` (FK users), `aksi` enum(`dibuat`,`diubah`), `perubahan` JSON nullable, `created_at` |
| `tugas` | `guru_id`, `mata_pelajaran_id`, `kelas_id`, `judul`, `deskripsi` nullable, `file_path` (500) nullable, `file_name` nullable, `deadline` datetime, timestamps |
| `pengumpulan_tugas` | `tugas_id`, `siswa_id`, `file_jawaban` (500), `file_name` nullable, `waktu_kumpul` datetime, `status` enum(`dikumpulkan`,`terlambat`,`dinilai`), `nilai` decimal(5,2) nullable, `catatan_guru` nullable, `dinilai_oleh` nullable (FK users), `dinilai_at` nullable, timestamps; **unique** (`tugas_id`,`siswa_id`) |

**Temuan REST FastAPI**:

- **REST FastAPI untuk nilai SUDAH mencatat riwayat.** `POST /api/nilai-semester` menulis `aksi='dibuat'` dan `PATCH/PUT` menulis `aksi='diubah'` beserta diff, dalam satu `_commit`. Jadi tidak ada temuan "riwayat tidak tercatat".
- Perbedaan yang harus disesuaikan di GraphQL: REST `POST` selalu **membuat baris baru** (tidak upsert berdasarkan unique key), dan `guru_id`/`kelas_id` dikirim dari payload. GraphQL harus **upsert** berdasarkan (`siswa`,`mapel`,`semester`,`tahun ajaran`) serta menurunkan `guru_id` dari pelaku dan `kelas_id` dari siswa.
- REST tugas/pengumpulan **tidak memeriksa kepemilikan guru** dan **tidak menolak deadline lampau**. GraphQL wajib menambahkan pemeriksaan itu.
- REST pengumpulan memakai `status` enum; saat memberi nilai, GraphQL perlu mengisi `dinilai_oleh`, `dinilai_at`, dan `status='dinilai'` (asumsi, mengikuti enum yang tersedia).
- `nilai_semester.guru_id` dan `kelas_id` **NOT NULL**, sedangkan input GraphQL yang diminta tidak memuat keduanya; resolver harus mengisinya.

### 6.9 Rencana kerja yang sudah dieksekusi (lihat bagian 7.1)

1. Buat input type dan mutation di `app/gql/`:
   - `simpanNilaiSemester` (upsert + riwayat dalam satu transaksi),
   - `buatTugas` / `ubahTugas` / `hapusTugas`,
   - `beriNilaiTugas`.
2. Tambahkan otorisasi per resolver: hanya guru, hanya mapel/kelas yang diajar, siswa anggota kelas, tugas milik guru.
3. Tambahkan validasi `BAD_USER_INPUT`, `NOT_FOUND`, `FORBIDDEN` tanpa detail internal.
4. Tulis tes baru (DB test terpisah) untuk riwayat, batas nilai 0–100, kepemilikan, role, atomisitas transaksi, deadline, dan `beriNilaiTugas`.
5. Jalankan `pytest`, `cek_login.sh`, `cek_registrasi.sh`, dan `php artisan test`.
6. Uji mutation nyata dengan token `guru1` dan `siswa1`, lalu perbarui `Docs/schema.graphql`.
7. Pastikan `git status --short` hanya menyentuh `app/gql`, `tests`, dan `Docs/schema.graphql`. **Jangan commit.**

---

## 7. Fase 5 — Mutation GraphQL, Otorisasi REST Mobile, Unggah Berkas, dan Audit Duplikasi (1 Desember 2026)

### 7.1 Mutation GraphQL

Berkas baru: `fastapi/app/gql/mutations.py`, `app/gql/types/nilai.py`, `app/gql/types/tugas.py`; `app/gql/schema.py` mendaftarkan `mutation=Mutation`.

| Mutation | Perilaku |
|---|---|
| `simpanNilaiSemester` | Upsert berdasarkan (`siswa_id`,`mata_pelajaran_id`,`semester`,`tahun_ajaran_id`); `guru_id` dari user login, `kelas_id` dari siswa; menulis `NilaiSemesterRiwayat` (`dibuat`/`diubah` + diff `lama→baru`) dalam satu transaksi |
| `buatTugas` | Guru pemilik mapel+kelas; deadline wajib dan tidak boleh lampau |
| `ubahTugas` | Hanya pemilik tugas; deadline baru tidak boleh lampau |
| `hapusTugas` | Hanya pemilik tugas |
| `beriNilaiTugas` | Hanya guru pemilik tugas; mengisi `nilai`, `catatan_guru`, `status='dinilai'`, `dinilai_oleh`, `dinilai_at` |

Aturan otorisasi/validasi:

- Hanya role `guru`; siswa/orang tua → `FORBIDDEN`; tanpa token → `UNAUTHENTICATED`.
- Guru harus mengajar kombinasi mapel+kelas siswa yang dinilai, dan tugas harus miliknya.
- Nilai di luar 0–100, `semester`/`status_lulus` tidak valid, atau deadline lampau → `BAD_USER_INPUT`.
- Entitas tidak ditemukan → `NOT_FOUND`; pesan error tidak memuat detail internal.
- Jika penulisan riwayat gagal, nilai ikut di-rollback (diuji dengan monkeypatch).

Tes: `fastapi/tests/test_graphql_mutations.py` (8 skenario) mencakup riwayat dibuat→diubah, batas nilai 101/-1, guru mapel/kelas lain, role siswa/orang tua, tanpa token, atomisitas, deadline lampau, kepemilikan tugas, `beriNilaiTugas`, serta `profilSiswa` tanpa kelas + normalisasi `hari`. Total tes GraphQL menjadi **25 passed**.

### 7.2 Otorisasi REST mobile dan unggah berkas

`app/api.py` tidak lagi memakai dependency role di level router; setiap endpoint memakai `require_roles(...)` sendiri:

- **Siswa** boleh membaca `materi`, `tugas`, `nilai-semester`, `absensi` — otomatis difilter ke kelas/dirinya; `kelas_id`/`siswa_id` yang menunjuk data lain → 403. `bank-soal` dan `tagihan` tetap 403.
- **Siswa** boleh `POST /pengumpulan-tugas`: `siswa_id` dipaksa miliknya, tugas harus dari kelasnya, `waktu_kumpul`/`status` dihitung server (`terlambat` bila lewat deadline), dan field penilaian (`nilai`, `catatan_guru`, `dinilai_oleh`, `dinilai_at`) dibuang. Pengumpulan yang sudah `dinilai` tidak bisa ditimpa.
- **Orang tua** boleh `GET /tagihan` dan `POST /pembayaran` hanya untuk anak tertaut `status='active'`. Pembayaran dipaksa `orang_tua_id` miliknya, `gross_amount` = nominal tagihan, `transaction_status='pending'`, `paid_at=null`; pelunasan tetap wewenang admin/webhook.
- Operasi tulis akademik/keuangan tetap `admin|akademik|guru` (keuangan: `admin|akademik`).

Endpoint unggah baru (multipart, `UploadFile`):

| Endpoint | Role | Kolom yang diperbarui |
|---|---|---|
| `POST /api/materi/{id}/upload` | admin/akademik/guru | `file_path`, `file_name` |
| `POST /api/tugas/{id}/upload` | admin/akademik/guru | `file_path`, `file_name` |
| `POST /api/pengumpulan-tugas/{id}/upload` | siswa pemilik atau guru/admin/akademik | `file_jawaban`, `file_name` |

Berkas disimpan `app/uploads.py` ke `UPLOAD_DIR` (default `storage/uploads/<kategori>`) dengan nama UUID. Ekstensi diizinkan: pdf, doc/docx, xls/xlsx, ppt/pptx, txt, jpg/jpeg/png/webp, zip/rar; ukuran maksimal **20 MB**; file kosong/ekstensi berbahaya → 422. `storage/` masuk `.gitignore`; `python-multipart` ditambahkan ke `requirements.txt`.

Tes: `fastapi/tests/test_rest_mobile.py` (4 skenario) untuk filter siswa, sanitasi pengumpulan, batas orang tua, dan ketiga endpoint unggah (termasuk ekstensi/ukuran).

### 7.3 Audit duplikasi API dan data lama

Audit dilakukan **sebelum** penghapusan apa pun. **Tidak ada berkas/route/data yang dihapus pada fase ini.**

| Objek | Temuan | Status |
|---|---|---|
| `src/routes/api.php` + 9 controller `Http/Controllers/Api` | Route Laravel fase 1 menduplikasi path `/api/*` yang kini diproksi nginx ke FastAPI (`location /api/ -> fastapi:8000`). Route Laravel memakai middleware `web`,`auth`,`role` dan tidak terjangkau lewat domain. | **Kandidat hapus** — menunggu persetujuan; Filament tidak memakai route ini |
| `backend/db/data` (621 MB) | Datadir MariaDB lama. Sudah `.gitignore`; hanya `db/conf.d/my.cnf` yang terlacak git. `src/.env` sudah `DB_CONNECTION=pgsql`, compose memakai `postgres:16-alpine`, dan data aktif ada di PostgreSQL. Terakhir diubah 23 Nov 2026. | **Kandidat hapus** — menunggu persetujuan; tidak dipakai runtime |
| PostgreSQL `scholanexa` | 38 tabel; data aktif: 13 users, 8 siswa, 3 guru, 3 kelas, 18 jadwal, 16 nilai, 4 tugas, 16 tagihan. | **Sumber data aktif** |

Rekomendasi: hapus route/controller Laravel yang duplikat dan datadir MariaDB setelah backup/konfirmasi, lalu perbarui laporan. Tanpa konfirmasi, keduanya dibiarkan.

### 7.4 Sinkronisasi dokumen

- `Docs/schema.graphql` diekspor ulang dari skema nyata: **172 baris**, memuat `type Mutation` beserta lima mutation.
- `Docs/openapi.yaml` di-generate dari `app.openapi()`: **28 path**, base path `/api`, skema keamanan `bearerAuth` (HTTP bearer/JWT), tanpa envelope `{success,message,data}`.
- Deskripsi OpenAPI mencantumkan kontrak sukses (objek/array atau pagination Laravel-style) dan error `{"message", "errors"}`.

### 7.5 Hasil verifikasi Fase 5

| Perintah / skenario | Hasil |
|---|---|
| `docker compose exec -T fastapi pytest -q` | **42 passed** (67 detik) |
| `bash Docs/cek_login.sh` | **PASS 20, FAIL 0, INFO 1**, exit 0 |
| `bash Docs/cek_registrasi.sh` | **PASS 41, FAIL 0, INFO 1**, exit 0 |
| `docker compose exec -T php php artisan test` | **28 passed (185 assertions)** |
| `docker compose exec -T php ./vendor/bin/pint --test` | **PASS 247 files** |
| Uji mutation nyata (`guru1`) | Buat nilai id 17 → ubah nilai 88; riwayat `dibuat`+`diubah`; lalu baris uji dihapus kembali |
| Uji role nyata (`siswa1`) | `simpanNilaiSemester` → `FORBIDDEN`, `data: null` |

Catatan: `python-multipart==0.0.34` (versi yang terpasang dan diuji di container) dipin di `requirements.txt`.

---

## 8. Fase 6 — Aplikasi Flutter Siswa Tahap 0–6 (5 Desember 2026)

### 8.1 Cakupan tahap

Aplikasi Flutter berada di `Mobile/` (Flutter 3.24.3 / Dart 3.5.3, nama package masih `projek`). Pekerjaan dibagi menjadi tujuh tahap:

| Tahap | Isi | Status |
|---|---|---|
| 0 | Fondasi: dependency, font Plus Jakarta Sans, design system coral pastel, klien HTTP/GraphQL, penyimpanan token, validator, formatter | Selesai |
| 1 | Autentikasi: login, daftar, OTP, lupa sandi (placeholder), sesi JWT, pemulihan sesi, penanganan 401 | Selesai |
| 2 | Router GoRouter + guard sesi/role; role `admin`/`akademik` ditolak di mobile | Selesai |
| 3 | Shell siswa 5 tab (Beranda, Jadwal, Belajar, Nilai, Akun) + beranda | Selesai |
| 4 | Tab Jadwal: pemilih hari, GraphQL `jadwal(hari:)`, status selesai/berlangsung/akan datang | Selesai |
| 5 | Ringkasan beranda: Tugas & PR dari `/api/tugas` + `/api/pengumpulan-tugas`, rata-rata dari `/api/nilai-semester` | Selesai |
| 6 | Tab Belajar: materi, tugas, detail, penyaring mapel, unggah/ganti jawaban, nilai + catatan guru | Selesai |

### 8.2 Tab Belajar

- Sub-tab **Materi** dan **Tugas** dengan chip mata pelajaran, bottom sheet filter, pull-to-refresh, serta keadaan loading, kosong, dan gagal. Refresh juga memperbarui ringkasan tugas di beranda.
- **Detail materi** menampilkan mapel/guru, tanggal unggah, deskripsi, dan nama lampiran.
- **Detail tugas** menampilkan badge status, tenggat, instruksi, lampiran guru, area pemilih berkas, kartu jawaban terkirim, serta kartu nilai + catatan guru setelah dinilai.
- Status tugas dihitung dari pengumpulan dan tenggat:

| Kondisi | Status | Aksi |
|---|---|---|
| Belum ada pengumpulan, tenggat belum lewat | Belum Dikumpul | Boleh memilih berkas dan mengumpulkan |
| Sudah ada pengumpulan | Sudah Dikumpul | Boleh mengganti berkas |
| Pengumpulan berstatus `terlambat` | Terlambat | Boleh mengganti berkas |
| Pengumpulan berstatus `dinilai` | Dinilai | Tidak boleh mengganti; nilai + catatan ditampilkan |
| Belum ada pengumpulan, tenggat lewat | Terlambat | Pengumpulan pertama dikunci |

Catatan: backend masih menerima pengumpulan terlambat dengan status `terlambat`; UI mengunci pengumpulan pertama setelah tenggat agar sesuai mockup.

### 8.3 Kontrak API yang dipakai

| Kebutuhan | Endpoint |
|---|---|
| Daftar materi | `GET /api/materi` (semua halaman, `per_page` 20) |
| Daftar tugas | `GET /api/tugas` |
| Pengumpulan siswa | `GET /api/pengumpulan-tugas` (digabung per `tugas_id`) |
| Buat pengumpulan | `POST /api/pengumpulan-tugas` (`tugas_id`, `siswa_id`, `file_jawaban`, `file_name`, `waktu_kumpul`, `status`) |
| Unggah/ganti jawaban | `POST /api/pengumpulan-tugas/{id}/upload` (multipart `file`) |
| Profil lengkap | `GET /api/auth/me` (respons login tidak memuat `profil`) |

- Respons `POST /api/pengumpulan-tugas` tidak mengembalikan ID, sehingga repository mengambil ulang pengumpulan berdasarkan `tugas_id` lalu mengunggah berkas.
- Batas unggahan mengikuti backend: **20 MB** (mockup menulis 10 MB) dengan ekstensi PDF, dokumen Office, gambar, teks, dan arsip.
- Belum ada route unduh `/api/uploads`, sehingga lampiran hanya ditampilkan nama berkasnya.
- Semua daftar memakai helper paginasi `muatSemuaHalaman` agar data tidak terpotong 20 baris pertama.

### 8.4 Struktur dan berkas utama

| Area | Berkas |
|---|---|
| Pemilih berkas | `core/files/berkas_picker.dart`, `core/files/file_selector_berkas_picker.dart` |
| Paginasi | `core/network/api_pagination.dart` |
| Model | `Siswa/models/materi_item.dart`, `Siswa/models/tugas_item.dart` |
| Repository & provider | `Siswa/data/belajar_repository.dart`, `Siswa/state/belajar_providers.dart` |
| Halaman | `Siswa/belajar/belajar_page.dart`, `materi_detail_page.dart`, `tugas_detail_page.dart` |
| Tampilan bersama | `Siswa/belajar/tugas_tampilan.dart`, `detail_header.dart` |
| Integrasi | `Siswa/home_page.dart` (tab index 2), `Landingpage/state/auth_controller.dart` (pengayaan profil) |
| Dependency | `file_selector: ^1.0.3` (kompatibel dengan Flutter 3.24.3) |

Pemilih berkas diabstraksi sebagai `PemilihBerkas` dan disediakan lewat provider, sehingga widget test memakai fake tanpa membuka dialog native.

### 8.5 Hasil verifikasi Fase 6

| Perintah | Hasil |
|---|---|
| `dart format lib test` | Rapi |
| `flutter analyze` | **0 issue** |
| `flutter test` | **73 test lulus** |
| `flutter build web --release` | **Sukses** (`build/web`) |

Verifikasi ke backend live belum dijalankan pada sesi ini karena Docker/WSL tidak tersedia; kontrak dicocokkan langsung dengan route, serializer, dan model FastAPI. Seluruh perubahan Flutter masih berupa working tree (belum di-commit).

---

## 9. Pemetaan Gantt Chart & Posisi Iterasi

### 9.1 Acuan

File acuan: **`Docs/Gantt Chart ScholaNexa.html`**. Isinya: estimasi **22 minggu** mulai **Senin, 23 November 2026**, dengan **Fase 0**, **Iterasi 1–5**, **Stabilisasi MVP**, dan **Rilis**:

| Fase / Iterasi | Minggu | Fokus |
|---|---|---|
| Fase 0 – Persiapan & desain | M1–2 | Setup Docker/Laravel/Filament/Flutter/Git, wireframe, ERD, migrasi, spesifikasi API |
| Iterasi 1 – Autentikasi, master data, fondasi mobile | M3–6 | Registrasi/OTP/login, REST + token + role, user/role, master data, jadwal, fondasi Flutter |
| Iterasi 2 – Pembelajaran inti | M7–9 | Materi, tugas + pengumpulan + penilaian, nilai semester + riwayat, UI Flutter |
| Iterasi 3 – Pembayaran online (Midtrans) | M10–12 | Tagihan/pembayaran, integrasi Midtrans, webhook + signature, uji sandbox |
| Stabilisasi MVP | M13–14 | Integration test, bug fixing, UAT internal; **rilis MVP v1.0** |
| Iterasi 4 – Penyempurnaan akademik & UX | M15–18 | Lupa password, biaya sekolah, absensi, bank soal, log aktivitas, beranda, profil ganti email |
| Iterasi 5 – Konfigurasi & pelaporan | M19–20 | Pengaturan website, pelaporan & monitoring |
| Rilis & penutupan | M21–22 | Regression/security test, deploy, backup, SMTP produksi, APK/IPA, UAT final; **go-live v1.1** |

### 9.2 Posisi kalender vs progres nyata

- **Secara kalender (5 Des 2026)**: kita berada di **Minggu 2 dari 22**, yaitu **Fase 0 – Persiapan & desain** (M1–2). Iterasi 1 baru dijadwalkan mulai **Minggu 3 (7 Des 2026)**.
- **Secara progres fitur**: backend sudah **melewati Fase 0** dan **sebagian besar Iterasi 1–2**; Flutter siswa **tahap 0–6** (fondasi, auth, router, beranda, jadwal, ringkasan, Belajar) sudah berjalan sehingga **mendahului jadwal Gantt**. Yang belum: **Midtrans**, **UI Guru/Orangtua**, tab Nilai/Absensi/SPP/Bank Soal siswa, serta beberapa item Iterasi 4–5.
- **Kesimpulan**: jadwal Gantt masih di Fase 0, tetapi realisasi backend setara **akhir Iterasi 2** dan alur inti Flutter siswa setara **Iterasi 1–2**. Iterasi berikutnya yang paling menentukan adalah **UI Guru/Orangtua + tab siswa lain** lalu **Midtrans (Iterasi 3)**.

### 9.3 Status per item Gantt

| Fase / Iterasi | Item Gantt | Status | Bukti / catatan |
|---|---|---|---|
| Fase 0 | Setup Docker, Laravel, Filament, Flutter, Git | **Selesai** | Docker, Laravel, Filament, Git, dan proyek Flutter (`Mobile/`) ada |
| Fase 0 | Wireframe & UI/UX (mobile + web) | **Belum terverifikasi** | Tidak ada artefak wireframe di repo; PRD/BRD ada |
| Fase 0 | ERD final, migrasi DB, spesifikasi API | **Selesai** | `ERD/CATATAN-ALIGNMENT.md`, migration, `Docs/openapi.yaml` |
| Iterasi 1 | Registrasi, OTP email, login/logout | **Selesai** | FastAPI + Mailpit; `cek_registrasi.sh` PASS 41 |
| Iterasi 1 | REST API + token + otorisasi role | **Selesai** | JWT (bukan Sanctum), `require_roles`; `cek_login.sh` PASS 20 |
| Iterasi 1 | Manajemen user & role (Admin) | **Selesai** | `UserResource`, `Role`, policy |
| Iterasi 1 | Master data TU: siswa, guru, ortu, kelas, mapel | **Selesai** | Model, seeder, Filament resource |
| Iterasi 1 | Jadwal + validasi bentrok | **Selesai** | `JadwalService::cekBentrok` + `JadwalValidationTest` |
| Iterasi 1 | Fondasi Flutter: navigasi, tema, token, auth | **Selesai** | Tahap 0–2: tema, klien API, sesi JWT, guard role, 73 test Flutter |
| Iterasi 1 | Testing & perbaikan Iterasi 1 | **Sebagian** | pytest 42, Laravel 28, Flutter 73; UAT belum |
| Iterasi 2 | Materi (unggah/lihat/unduh) | **Selesai (REST + unggah)** | `materi` REST + Filament + `POST /materi/{id}/upload`; endpoint unduh belum ada |
| Iterasi 2 | Tugas, pengumpulan file, penilaian tugas | **Selesai (REST + GraphQL)** | CRUD, unggah lampiran/jawaban, sanitasi pengumpulan siswa, `beriNilaiTugas` |
| Iterasi 2 | Nilai semester, catatan guru, status lulus + riwayat | **Selesai (REST + GraphQL)** | REST + riwayat; GraphQL upsert + riwayat satu transaksi |
| Iterasi 2 | UI Flutter siswa, guru, orang tua | **Sebagian** | Siswa tahap 0–6 selesai (beranda, jadwal, Belajar); Guru/Orangtua belum |
| Iterasi 2 | Testing & perbaikan Iterasi 2 | **Sebagian** | 42 tes FastAPI, 28 tes Laravel, 73 tes Flutter; UAT belum |
| Iterasi 3 | Tagihan & riwayat pembayaran + override | **Selesai** | REST/Filament `Tagihan`, `TransaksiPembayaran` |
| Iterasi 3 | Integrasi Midtrans + WebView Flutter | **Belum** | Hanya kolom `midtrans_transaction_id`/`midtrans_response` |
| Iterasi 3 | Webhook Midtrans + validasi signature | **Belum** | Belum ada endpoint webhook |
| Iterasi 3 | Uji sandbox Midtrans end-to-end | **Belum** | — |
| Stabilisasi MVP | Integration test, bug fixing, UAT internal | **Belum** | — |
| Iterasi 4 | Lupa password via email | **Belum** | Tidak ada endpoint forgot/reset |
| Iterasi 4 | Manajemen biaya sekolah | **Selesai** | `BiayaSekolahResource` |
| Iterasi 4 | Absensi (guru input, siswa/ortu lihat) | **Selesai (backend)** | REST + Filament; UI mobile belum |
| Iterasi 4 | Bank soal kelas 12 | **Selesai (backend)** | REST + Filament; UI mobile belum |
| Iterasi 4 | Log aktivitas pengguna | **Selesai** | `activity_log`, widget log |
| Iterasi 4 | Beranda 3 role mobile + dashboard Admin/TU | **Sebagian** | Dashboard Filament + beranda siswa ada; beranda Guru/Orangtua belum |
| Iterasi 4 | Profil: ganti email dengan OTP | **Belum** | Belum ada endpoint |
| Iterasi 4 | Testing & perbaikan Iterasi 4 | **Sebagian** | Backend saja |
| Iterasi 5 | Pengaturan website (logo, hero, kontak) | **Selesai** | REST + Filament |
| Iterasi 5 | Pelaporan & monitoring | **Belum** | Belum ada modul laporan |
| Rilis | Regression & security test | **Belum** | — |
| Rilis | Deploy Docker, backup, SMTP produksi | **Belum** | Baru lingkungan dev/Mailpit |
| Rilis | Build APK/IPA & publikasi store | **Sebagian** | `flutter build web --release` sukses; APK/IPA belum dibangun |
| Rilis | UAT final & dokumentasi | **Sebagian** | BRD/PRD/OpenAPI/laporan ada, UAT belum |

### 9.4 Sisa pekerjaan berdasarkan catatan terakhir

Urutan prioritas yang disarankan:

1. **Lanjutan Flutter**: UI Guru dan Orangtua, tab Nilai/Absensi/SPP/Bank Soal siswa, konsumsi mutation GraphQL, serta build APK/IPA.
2. **Midtrans** (Iterasi 3): integrasi, webhook + validasi signature, uji sandbox.
3. **Iterasi 4 yang belum**: lupa password, beranda mobile 3 role, profil ganti email dengan OTP.
4. **Iterasi 5**: pelaporan & monitoring.
5. **Rilis**: regression/security test, deploy + backup + SMTP produksi, build APK/IPA, UAT final.
6. **Pembersihan duplikasi** (menunggu persetujuan): hapus route/controller API Laravel yang tertimpa nginx dan datadir MariaDB lama (bagian 7.3).

### 9.5 Penyimpangan dari Gantt yang perlu dicatat

- Gantt menyebut **token Sanctum**; implementasi memakai **JWT + `api_sessions`**.
- Gantt menempatkan Flutter paralel sejak Iterasi 1; implementasi **sudah dimulai dan alur siswa tahap 0–6 selesai** (mendahului kalender), tetapi UI Guru/Orangtua belum.
- Gantt menempatkan Midtrans di Iterasi 3; saat ini baru tersedia **kolom dan CRUD pembayaran**, belum ada integrasi/webhook.
- Beberapa item Iterasi 4–5 (absensi, bank soal, biaya sekolah, pengaturan website, log aktivitas) sudah selesai lebih awal di backend, tetapi belum punya UI mobile.

---

## 10. Keputusan Penting

1. **ERD sebagai acuan tunggal** — selisih dengan kode diselesaikan ke arah ERD, bukan sebaliknya.
2. **`aksi` bukan `aksis`** — ERD 3 salah ketik; kolom riwayat tetap `aksi` enum(`dibuat`,`diubah`) tanpa `catatan_guru`.
3. **Riwayat nilai bersifat audit** — tidak bisa dibuat/diedit/dihapus dari panel.
4. **Role ERD = role aplikasi** — Shield `super_admin` diganti `admin` supaya satu istilah untuk satu peran.
5. **Dua jalur akses** — admin/akademik lewat panel Filament; siswa/guru/orang tua lewat API mobile.
6. **Satu database, dua runtime** — Laravel dan FastAPI memakai skema tabel yang sama (PostgreSQL), FastAPI hanya membaca/menulis lewat model SQLAlchemy sendiri.
7. **Keamanan** — argon2id untuk hashing, JWT berdurasi 120 menit untuk API mobile, otorisasi dicek di backend (policy/dependency), bukan hanya disembunyikan di UI.
8. **Zona waktu** — Laravel memakai `APP_TIMEZONE=Asia/Jakarta`; semua penulisan `datetime` FastAPI memakai satu helper `now_local()` (naive WIB) agar konsisten dengan Laravel. Serialisasi respons tetap mengubahnya ke UTC berakhiran `Z` (`iso_datetime`).

---

## 11. Temuan & Selisih yang Perlu Ditindaklanjuti

Tabel ini diperbarui 5 Desember 2026. Kolom **Status** menandai temuan yang sudah tertutup.

| # | Temuan | Status 5 Des 2026 | Dampak / saran |
|---|---|---|---|
| 1 | `Docs/openapi.yaml` mendeskripsikan base URL `/api/v1`, autentikasi **Laravel Sanctum**, dan envelope respons `{success, message, data}` — sedangkan implementasi FastAPI memakai `/api/`, **JWT**, dan objek data polos tanpa envelope | **Selesai** — `openapi.yaml` di-generate dari `app.openapi()`: 28 path, `bearerAuth`, tanpa envelope | Dokumen ikut berubah bila kontrak FastAPI berubah; generate ulang saat rilis |
| 2 | Endpoint di spec yang belum ada di FastAPI: forgot/reset-password, webhook Midtrans, unduh berkas, beranda | **Sebagian** — register/verify-otp/resend-otp/unggah sudah ada | Prioritaskan forgot/reset-password, webhook Midtrans, dan endpoint unduh |
| 3 | `nginx` memproxy seluruh `/api/` ke FastAPI, sehingga **route REST API Laravel** (fase 1) tertimpa dan tidak terjangkau lewat domain | **Teridentifikasi** — audit bagian 7.3; route/controller Laravel duplikat, belum dihapus | Hapus route/controller duplikat setelah persetujuan; Filament tidak terdampak |
| 4 | Model FastAPI belum lengkap (sebelumnya 19 dari 23 tabel) | **Selesai** — `EmailOtp`, `ApiSession`, `SiswaOrangTua`, `GuruMataPelajaran`, `Role`, `ModelHasRole`, `Activity` sudah ditambahkan | Endpoint CRUD untuk tabel tersebut belum semua dibuat |
| 5 | `fastapi/app/config.py` default host `postgres:5432`, padahal service compose bernama `db` | **Selesai** — default sudah `db:5432` | — |
| 6 | FastAPI belum memiliki test | **Selesai** — 42 tes di PostgreSQL: auth, OpenAPI, GraphQL baca/mutation, REST mobile + unggah | Perluas ke skenario webhook/Midtrans saat fitur dibuat |
| 7 | Direktori `db/data` (data MariaDB lama, 621 MB) masih ada di mesin lokal (sudah `.gitignore`) | **Teridentifikasi** — tidak dipakai runtime (Laravel/compose memakai PostgreSQL); belum dihapus | Backup lalu hapus setelah persetujuan |
| 8 | Docker/WSL tidak tersedia pada sesi sebelumnya | **Selesai** — seluruh validasi Fase 3 dijalankan di Docker | — |
| 9 | Login mobile menolak `admin`/`akademik`, tetapi `academic_router`/`finance_router` mengizinkan role tersebut | **Selesai (mobile)** — role dicek per endpoint; siswa/orang tua punya akses terbatas dan terfilter | `admin`/`akademik` tetap tidak bisa login mobile; jika dibutuhkan, perlu keputusan produk |
| 10 | Rate limiter in-memory per proses (login/register/verify 10/menit, resend 5/menit) | **Belum** | Batas berlaku per proses; multi-worker/multi-replica butuh Redis |
| 11 | SMTP hanya diuji ke Mailpit lokal | **Belum** | Pengiriman SMTP eksternal/TLS produksi belum diverifikasi |
| 12 | `php` entrypoint menjalankan `project:init` (`migrate:fresh --seed`) setiap container start | **Selesai** — `.env` tidak lagi ditimpa; `project:init` hanya jalan bila `RUN_PROJECT_INIT=true` | Set `RUN_PROJECT_INIT=true` hanya saat inisialisasi awal |
| 13 | `Docs/cek_login.sh` belum memuat alur registrasi penuh | **Selesai (terpisah)** — `Docs/cek_registrasi.sh` menguji register → OTP Mailpit → verify → `/me` (PASS 41) | Dua skrip dijalankan berurutan |
| 14 | GraphQL baru menyediakan operasi baca; mutation nilai/tugas belum ada | **Selesai** — lima mutation + tes; `schema.graphql` 172 baris | Flutter siswa sudah membaca REST/GraphQL; mutation belum dikonsumsi |
| 15 | Docker/WSL tidak tersedia pada sesi Flutter (5 Des 2026) | **Teridentifikasi** — verifikasi live backend belum dijalankan; kontrak dicocokkan dengan route/serializer FastAPI | Jalankan uji end-to-end Flutter ↔ backend saat Docker tersedia |
| 16 | Backend belum punya route unduh `/api/uploads` dan CORS untuk Flutter web | **Belum** | Lampiran hanya tampil nama; Flutter web perlu CORS, sementara ini gunakan Linux desktop |

---

## 12. Status Pekerjaan

> Catatan istilah: "Fase 1–6" di laporan ini adalah fase kerja internal. Gantt Chart memakai istilah **Fase 0 + Iterasi 1–5 + Stabilisasi + Rilis**; pemetaannya ada di bagian 9.

- **Posisi Gantt (5 Des 2026)**: kalender **Minggu 2 dari 22 (Fase 0)**; realisasi backend setara **akhir Iterasi 2**, Flutter siswa tahap 0–6 sudah berjalan (mendahului kalender).
- **Iterasi berikutnya**: **UI Guru/Orangtua + tab siswa lain** → **Midtrans (Iterasi 3)**.
- **Fase 1 (ERD → Laravel)**: selesai dan tervalidasi penuh pada 20 Nov 2026 (migrate/seed, `project:init`, test, Pint).
- **Fase 2 (FastAPI + dokumen + PostgreSQL)**: selesai; diverifikasi ulang pada 29 Nov 2026 setelah Docker tersedia.
- **Fase 3 (registrasi/OTP + sesi JWT + perbaikan startup)**: selesai dan tervalidasi pada 29 Nov 2026.
  - `pytest` **4 passed**; `php artisan test` **21 passed (115 assertions)**; Pint **243 files PASS**.
  - `cek_login.sh` **PASS 20, FAIL 0, INFO 1**, exit 0.
  - Alur registrasi nyata a–f lulus (register → OTP Mailpit → verify → token → `/me` → kode dipakai ulang ditolak; 3 salah lalu kode benar → 429; resend 429/200 generik; validasi role/password/NIS).
  - Akun uji sudah dibersihkan; database kembali 13 akun demo + 2 siswa tanpa akun.
- **Fase 4 (GraphQL baca + autentikasi)**: selesai dan tervalidasi pada 1 Des 2026.
  - `pytest` **30 passed**; `cek_login.sh` **PASS 20/FAIL 0**; `cek_registrasi.sh` **PASS 41/FAIL 0**.
  - Query nyata `guru1`, `siswa1`, dan `orangtua1` berhasil; N+1 **24 jadwal → 7 kueri**; `Docs/schema.graphql` 112 baris.
  - Penyesuaian lanjutan selesai: urutan hari kronologis, `kelas` seragam objek, validasi `siswaId` guru.
- **Fase 5 (mutation GraphQL + otorisasi REST + unggah berkas + audit)**: selesai dan tervalidasi pada 1 Des 2026.
  - `pytest` **42 passed**; `php artisan test` **28 passed (185 assertions)**; Pint **247 files PASS**.
  - `cek_login.sh` **PASS 20/FAIL 0/INFO 1**; `cek_registrasi.sh` **PASS 41/FAIL 0/INFO 1**.
  - `Docs/schema.graphql` 172 baris (memuat `Mutation`); `Docs/openapi.yaml` 28 path dengan `bearerAuth`.
  - Audit duplikasi dilaporkan di bagian 7.3; **belum ada penghapusan** route/controller Laravel maupun `db/data` karena menunggu persetujuan.
- **Fase 6 (aplikasi Flutter siswa tahap 0–6)**: selesai dan tervalidasi pada 5 Des 2026.
  - `flutter analyze` **0 issue**; `flutter test` **73 test lulus**; `flutter build web --release` **sukses**.
  - Cakupan: fondasi, autentikasi/sesi JWT, router guard role, shell 5 tab, beranda, jadwal GraphQL, ringkasan tugas/nilai, Belajar (materi/tugas, detail, unggah/ganti jawaban, nilai + catatan guru).
  - Backend tidak diubah; kontrak REST/GraphQL mengikuti implementasi FastAPI yang ada.
  - Verifikasi live backend belum dijalankan karena Docker/WSL tidak tersedia pada sesi ini.
- **Belum di-commit**: seluruh perubahan backend dan Flutter masih berupa working tree (commit terakhir: `e3c2851 Push update fastapi1`).

---

## 13. Cara Menjalankan & Memvalidasi

> **Peringatan:** entrypoint `php` hanya menjalankan `project:init` (`migrate:fresh --seed`) bila `RUN_PROJECT_INIT=true`; default-nya tidak. Jangan set `true` bila data dev masih dibutuhkan karena perintah itu **menghapus seluruh data**. Entrypoint juga tidak lagi menimpa `.env` yang sudah ada.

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
bash Docs/cek_registrasi.sh

# 5. Cek skema database (harus decimal(5,2) untuk kolom nilai)
docker compose exec -T db psql -U scholanexa -d scholanexa \
  -c "\d nilai_semester"

# 6. API mobile (docs interaktif)
#    https://localhost/api/docs   (atau https://scholanexa.test/api/docs bila host di-set)
curl -k -X POST https://localhost/api/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"guru1@scholanexa.test","password":"password"}'

# 7. GraphQL baca (token dari login di atas)
curl -k https://localhost/api/graphql \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer <TOKEN>" \
  -d '{"query":"{ me { id name role } jadwal { hari kelas { namaKelas } mataPelajaran { namaMapel } } }"}'

# 8. GraphQL mutation nilai (khusus guru; siswa/orang tua -> FORBIDDEN)
curl -k https://localhost/api/graphql \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer <TOKEN_GURU>" \
  -d '{"query":"mutation { simpanNilaiSemester(siswaId: 1, mataPelajaranId: 1, tahunAjaranId: 2, semester: \"ganjil\", nilai: 85) { id nilai } }"}'

# 9. Unggah berkas (multipart)
curl -k -X POST https://localhost/api/materi/1/upload \
  -H "Authorization: Bearer <TOKEN_GURU>" \
  -F 'file=@contoh.pdf'

# 10. Ekspor ulang skema GraphQL dari skema nyata
docker compose exec -T fastapi python -c \
  "from app.gql.schema import schema; open('/tmp/schema.graphql','w').write(schema.as_str())"
docker cp scholanexa_fastapi:/tmp/schema.graphql Docs/schema.graphql

# 11. Mailpit (email OTP) — buka http://localhost:8025
#     Alur registrasi manual:
#     POST /api/auth/register  -> ambil OTP di Mailpit -> POST /api/auth/verify-otp

# 12. Aplikasi Flutter
cd Mobile
flutter pub get
flutter analyze          # 0 issue
flutter test             # 73 test lulus
flutter build web --release
flutter run -d linux     # gunakan desktop; Flutter web butuh CORS di FastAPI
```

---

---

## 14. Pembaruan Iterasi 7–23 (9–16 Desember 2026)

Rincian teknis tiap iterasi ada di `Mobile/CATATAN-ALIGNMENT.md` dan
`progress.md`. Ringkasannya:

| Iterasi | Tanggal | Hasil |
|---|---|---|
| 7 | 9 Des 2026 | **Absensi Guru** dari aplikasi (Jadwal/Beranda); guru hanya mengelola absensi jadwal miliknya |
| 8 | 9 Des 2026 | **Bank Soal**: guru unggah PDF, siswa kelas 12 melihat/mengunduh; isolasi kepemilikan |
| 9 | 10 Des 2026 | **Ganti Email dengan OTP** untuk guru |
| 10 | 10 Des 2026 | **Status kelulusan** dan **daftar siswa per kelas** dengan pencarian |
| 11 | 10 Des 2026 | **Ubah/hapus** materi, tugas, dan bank soal (termasuk ganti lampiran opsional) |
| 12 | 12 Des 2026 | **Rekap absensi guru** dan **pratinjau PDF** bank soal di aplikasi |
| 13 | 12 Des 2026 | **Rekap absensi siswa & orang tua** dengan komponen bersama |
| 14 | 12 Des 2026 | **Penyederhanaan struktur folder** mobile (`core/shared/auth/role`) |
| 15 | 14 Des 2026 | **Tagihan Orang Tua & Midtrans Snap** (checkout, WebView, webhook) |
| 16 | 14 Des 2026 | **Autentikasi & OTP selesai**: login Google, lupa sandi, reset sandi |
| 17 | 14 Des 2026 | **Modul Siswa selesai**: ganti email, bank soal, bantuan, pengaturan, status SPP |
| 18 | 15 Des 2026 | **Modul Guru selesai**: Bantuan & Pengaturan Akun; aturan Docker di `Batasan.md` |
| 19 | 15 Des 2026 | **Midtrans Orang Tua aman**: config endpoint, checkout idempoten, webhook signature + nominal |
| 20 | 15 Des 2026 | **Modul Orang Tua selesai**: akun, anak terhubung, Bantuan, Pengaturan, Ganti Email |
| 21 | 15 Des 2026 | **Kepatuhan Android 13+**: `minSdk 33`, cek `sdkInt`, blokir web/desktop/emulator |
| 22 | 15 Des 2026 | **Reset data dummy**: 10 mapel baru, `DataAwalSeeder`, `AdminAwalSeeder`, IP Wi-Fi `192.168.1.6` |
| 23 | 16 Des 2026 | **Rencana blackbox/UAT** di `Docs/Blackbox_Testing_ScholaNexa.md` |

### 14.1 Data setelah reset (Iterasi 22)

- Dihapus: seluruh akun demo, guru, orang tua, jadwal, materi, tugas,
  pengumpulan, nilai, absensi, bank soal, tagihan, transaksi, dan biaya
  sekolah. Backup sebelum reset: `/tmp/scholanexa-backup-20261215-123630.sql`.
- Disisakan: role/permission, 2 tahun ajaran, kelas `10-A`/`11-A`/`12-A`,
  **10 mata pelajaran** (Bahasa Indonesia, Bahasa Inggris, Pendidikan Agama,
  Pendidikan Pancasila, Matematika, Sejarah, PJOK, Informatika, Seni Prakarya,
  Mulok), pengaturan website, dan admin `admin@scholanexa.test` / `password`
  untuk panel web. (Dua siswa tanpa akun `2026999001`/`2026999002` dari reset
  Iterasi 22 kemudian dihapus pada Iterasi 25.)
- Kode mapel lama `IPA-01`/`IPS-01` diganti `PAI-01`/`SEJ-01` pada seeder demo
  agar `DatabaseSeeder` tetap konsisten bila dipakai lagi.

### 14.2 Status & verifikasi (16 Desember 2026)

| Area | Status |
|---|---|
| Mobile Siswa, Guru, Orang Tua | Selesai, seluruh tab berfungsi |
| Android 13+ | Ditegakkan di `minSdk` dan runtime |
| Testing otomatis | FastAPI **63 passed**, Laravel **23 passed (169 assertions)**, `flutter analyze` 0 issue, `flutter test` **131 passed** |
| Blackbox/UAT | Rencana siap di `Docs/Blackbox_Testing_ScholaNexa.md`; eksekusi di HP fisik belum dilakukan |
| Kesiapan rilis | ±52% — tertahan release signing/`applicationId`, key Midtrans/Google, TLS valid untuk build release, dan UAT |

### 14.3 Langkah berikutnya

1. Jalankan suite `Docs/Blackbox_Testing_ScholaNexa.md`: siapkan akun dari nol
   lalu eksekusi 79 kasus.
2. Isi `MIDTRANS_SERVER_KEY`/`CLIENT_KEY` dan `GOOGLE_CLIENT_IDS`, lalu uji
   sandbox dan login Google.
3. Tetapkan `applicationId` final, keystore release, SHA-1/SHA-256, dan bangun
   ulang APK release (APK lama dibuat sebelum `minSdk 33`).
4. Commit perubahan yang belum masuk repo.

---

## 15. Pembaruan Iterasi 25 — Registrasi Mandiri & Login Google (17 Desember 2026)

### 15.1 Ringkasan

Pendaftaran siswa dan orang tua kini mengisi biodata lengkap dan langsung
tercatat di database. Siswa boleh memakai NIS baru tanpa menunggu admin;
kelas tetap diatur admin belakangan. Dua siswa contoh dari reset sebelumnya
dihapus sehingga database mulai dari kondisi bersih.

### 15.2 Perubahan Backend

| Area | Perubahan |
|---|---|
| Registrasi siswa | `POST /api/auth/register` menerima `alamat` (wajib untuk siswa) dan `nomor_telepon` (wajib). NIS baru langsung membuat baris `siswa` dengan `kelas_id = NULL`; NIS lama tanpa akun/belum terverifikasi boleh diklaim ulang, NIS yang sudah terverifikasi ditolak |
| Registrasi orang tua | Data diri disimpan ke `orang_tua`; NIS anak wajib sudah ada di `siswa`, jika belum ditolak dengan pesan `NIS anak belum terdaftar.`; relasi `siswa_orang_tua` dibuat `active` dengan `linked_via = 'nis'` |
| Login Google | Akun baru siswa boleh memakai NIS baru (membuat `siswa` tanpa kelas); orang tua wajib NIS anak terdaftar; relasi memakai `linked_via = 'google'`; pendaftaran OTP yang belum selesai dibersihkan sebelum NIS diklaim |
| Skema | `siswa.kelas_id` menjadi nullable; constraint `linked_via` menerima `google`. Migrasi Laravel `2026_12_17_000001_allow_nullable_siswa_kelas_and_google_link.php`, migrasi awal, model/serializer/GraphQL, endpoint tagihan/bank soal/unggah, dan resource admin disesuaikan agar aman saat kelas masih kosong |
| Data contoh | `SiswaTanpaAkunSeeder` dihapus beserta panggilannya; migrasi baru menghapus `2026999001`/`2026999002` hanya jika belum diklaim dan tidak punya data turunan |

### 15.3 Perubahan Mobile

- Form registrasi siswa menambah **Alamat** dan **Nomor Telepon**; orang tua
  mengisi **Nomor Telepon**. Info bahwa kelas diisi admin ditampilkan pada
  form siswa.
- Repository/controller meneruskan field baru ke API; validasi telepon/alamat
  ditambahkan. Pesan error Google (konfigurasi kosong, token gagal, dsb.)
  diterjemahkan menjadi pesan yang bisa ditindaklanjuti di banner login.
- Test mobile diperbarui/ditambah untuk registrasi siswa/orang tua, NIS baru,
  orang tua dengan NIS belum terdaftar, dan error Google.

### 15.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | **0 issue** |
| `flutter test` | **135 passed** |
| `python3 -m compileall -q app tests` (FastAPI) | Sukses |
| `pytest` FastAPI / test Laravel | **Belum dijalankan ulang** — Docker tidak aktif pada lingkungan iterasi ini; migrasi juga belum diterapkan ke DB live |
| Migrasi data contoh | Akan berjalan saat `php artisan migrate` dijalankan pada stack aktif |

Catatan: referensi siswa contoh pada bagian 5 (Fase 3) dan Iterasi 22 adalah
catatan historis; kondisi terkini tidak lagi menyimpan siswa contoh.

---

## 16. Pembaruan Iterasi 26 — Perbaikan Login & Konfigurasi Google (17 Desember 2026)

### 16.1 Ringkasan

Dua kendala login diperbaiki: pesan untuk email yang belum terdaftar kini
eksplisit, dan konfigurasi Google Sign-In tidak lagi memerlukan build ulang
aplikasi saat Web Client ID diisi di backend.

### 16.2 Perubahan

| Area | Perubahan |
|---|---|
| Login email | `POST /api/auth/login` membalas `401` dengan `Maaf, akun Anda tidak terdaftar.` bila email tidak ada; password salah tetap `Email atau password salah.` |
| Konfigurasi Google | Endpoint publik `GET /api/auth/google/config` mengembalikan `enabled` dan `server_client_id` (item pertama `GOOGLE_CLIENT_IDS`) |
| Mobile Google | `PluginGoogleAuthClient` mengambil `server_client_id` dari backend bila `GOOGLE_SERVER_CLIENT_ID` tidak diisi saat build; define build-time tetap didukung sebagai override. Pesan error membedakan konfigurasi server kosong dan OAuth Android (`package`/SHA-1) tidak cocok |
| Test | Test backend untuk pesan login dan endpoint config Google ditambahkan; test mobile untuk pesan akun belum terdaftar dan config server kosong ditambahkan |

### 16.3 Konfigurasi Login Google

1. Di Google Cloud Console, buat **OAuth 2.0 Client ID** tipe **Web application**
   (gunakan sebagai `GOOGLE_CLIENT_IDS`).
2. Buat **OAuth 2.0 Client ID** tipe **Android** dengan package
   `com.example.projek` dan SHA-1 keystore yang dipakai build (debug/release).
3. Isi `GOOGLE_CLIENT_IDS=<web-client-id>.apps.googleusercontent.com` di
   `Backend/.env`, lalu buat ulang container FastAPI agar env terbaca.
4. `google-services.json` tidak wajib untuk package `google_sign_in`; Android
   tetap memerlukan Android OAuth client yang cocok dengan package + SHA-1.

### 16.4 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | **0 issue** |
| `flutter test` | **137 passed** |
| `python3 -m compileall -q app tests` (FastAPI) | Sukses |
| `pytest` FastAPI / test Laravel | **Belum dijalankan ulang** — Docker tidak aktif; 2 tes backend baru belum dieksekusi |
| Login Google end-to-end | Menunggu `GOOGLE_CLIENT_IDS` + OAuth Android diisi pengguna |

---

## 17. Pembaruan Iterasi 27 — Perbaikan Startup Docker (17 Desember 2026)

### 17.1 Ringkasan

Kegagalan startup `dcu` (`scholanexa_fastapi` unhealthy lalu `nginx` tidak
start) disebabkan oleh cold start Docker Desktop WSL2: container `fastapi`
dan `php` dibuat sebelum proxy bind mount WSL siap, sehingga `/app` dan
`/var/www/html` ter-mount sebagai direktori kosong. Perbaikan dibuat agar
container keluar dan di-restart otomatis sampai mount tersedia.

### 17.2 Perubahan

| Area | Perubahan |
|---|---|
| `Backend/docker-compose.yml` | `restart: unless-stopped` untuk `php`, `fastapi`, `nginx`; command `fastapi` memeriksa `/app/app/main.py` sebelum menjalankan `uvicorn` dan keluar bila mount kosong |
| `Backend/php/docker-entrypoint.sh` | Memeriksa `/var/www/html/artisan`; jika source belum terlihat, container keluar agar di-restart dan tidak lagi menjalankan `composer create-project` ke mount kosong |

### 17.3 Verifikasi

| Item | Status |
|---|---|
| `docker compose config -q` | Valid |
| `bash -n Backend/php/docker-entrypoint.sh` | Sukses |
| `git diff --check` | Bersih |
| `pytest` FastAPI | **70 passed** |
| Test Laravel | **27 passed (191 assertions)** |
| Migrasi `2026_12_17_000001_allow_nullable_siswa_kelas_and_google_link` | Sudah `Ran` di DB live |
| Recreate stack oleh agent | Tidak dilakukan (sesuai `Batasan.md`); pengguna menjalankan `dcu` dari `Backend` agar `php`, `fastapi`, dan `nginx` dibuat ulang dengan konfigurasi baru |

---

## 18. Pembaruan Iterasi 28 — OTP 4 Digit (17 Desember 2026)

### 18.1 Ringkasan

Kode OTP untuk registrasi, ganti email, dan reset sandi diubah dari 6 digit
menjadi **4 digit** di backend dan mobile agar lebih ringkas diisi pengguna.

### 18.2 Perubahan

| Area | Perubahan |
|---|---|
| `Backend/fastapi/app/auth_register.py` | `OTP_CODE_LENGTH = 4`; generator kode memakai `secrets.randbelow(10 ** OTP_CODE_LENGTH)`; `CODE_PATTERN = ^\d{4}$`; pesan validasi menjadi `Kode OTP harus 4 digit angka.` |
| `Backend/fastapi/tests/test_auth.py` | `wrong_otp` memakai kode 4 digit; assertion format kode menjadi `\d{4}` |
| `Mobile/lib/auth/widgets/otp_input.dart` | `OtpInput.length = 4` |
| `Mobile/lib/auth/pages/otp_page.dart` | Pesan validasi dan subjudul memakai 4 digit |
| `Mobile/lib/auth/pages/forgot_password_page.dart` | Validasi kode reset `^\d{4}$` dan pesan 4 digit |
| `Mobile/lib/auth/pages/change_email_page.dart` | Validasi `^\d{4}$`, batas input 4 digit, teks bantuan/hint 4 digit |
| `Mobile/lib/siswa/akun/bantuan_page.dart` | Teks bantuan "empat digit" |
| Tes mobile | Tes OTP, reset sandi, dan ganti email disesuaikan ke 4 digit |
| Dokumentasi & skrip | `Docs/cek_registrasi.sh`, `PRD_Final`, `BRD_Pemob_final`, `Mobile/README.md`, `Mobile/CATATAN-ALIGNMENT.md`, `progress.md` |

### 18.3 Verifikasi

| Item | Status |
|---|---|
| `flutter analyze` (Flutter 3.24.3) | **0 issue** |
| `flutter test` | **137 passed** |
| `pytest` FastAPI | Belum dijalankan ulang setelah perubahan OTP (hasil terakhir sebelum perubahan: **70 passed**); stack Docker berhenti saat verifikasi |
| `python3 -m compileall -q app tests` | Sukses |
| Cek generator & regex OTP 4 digit | Sukses (1000 sampel 4 digit, menolak 3/5 digit) |
| `bash -n Backend/Docs/cek_registrasi.sh` | Sukses |
| `git diff --check` | Bersih |

---

*Dokumen ini dibuat sebagai rekapitulasi kerja. Rincian alignment per tabel ada di `ERD/CATATAN-ALIGNMENT.md`.*
