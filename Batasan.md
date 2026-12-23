# Batasan Sistem & Pengembangan — ScholaNexa

Dokumen ini menjadi acuan wajib bagi seluruh developer/agent dalam mengembangkan, mengonfigurasi, dan mem-build ekosistem **ScholaNexa** (`Backend` dan `Mobile`).

---

## 1. Batasan Stack Backend (`Backend/`)

Backend menggunakan arsitektur **hybrid** di dalam Docker Compose (`Backend/docker-compose.yml`) dengan Nginx sebagai reverse proxy:

- **Web & Admin Panel (Laravel + Filament):**
  - **Framework:** Laravel `^12.0` (`laravel/framework`) dengan PHP `^8.2` (image container `php:8.3-fpm`).
  - **Admin Panel:** Filament `^3.3` (`filament/filament`), dilengkapi plugin:
    - `bezhansalleh/filament-shield` (manajemen role & permission)
    - `z3d0x/filament-logger` (activity logger)
    - `hasnayeen/themes`, `awcodes/light-switch`, `awcodes/overlook`, `aymanalhattami/filament-slim-scrollbar`, `diogogpinto/filament-auth-ui-enhancer`, `njxqlus/filament-progressbar`, `joaopaulolndev/filament-edit-profile`
    - `joshembling/image-optimizer`
  - **Frontend Asset (Web/Admin):** Vite `^6.2.6` + Tailwind CSS `^3.4.17`.
- **REST API & GraphQL Mobile (FastAPI):**
  - **Framework:** Python **FastAPI `0.115.6`** (`uvicorn[standard]==0.34.0`) untuk seluruh endpoint `/api/*` yang dikonsumsi aplikasi mobile.
  - **GraphQL:** `strawberry-graphql[fastapi]==0.342.0` (`/api/graphql`).
  - **ORM & Driver:** `SQLAlchemy==2.0.36` + `asyncpg==0.30.0`.
  - **Autentikasi & Utilitas:** `PyJWT==2.10.1`, `pydantic-settings==2.7.1`, `aiosmtplib==3.0.2`, `httpx==0.28.1`, `python-multipart==0.0.34`.
- **Reverse Proxy & Layanan Pendukung:**
  - **Nginx:** Meneruskan `/api/` ke `fastapi:8000` dan `/` ke `php:9000` (HTTPS TLSv1.2/TLSv1.3, batas unggahan `client_max_body_size 25M`).
  - **Mailpit (`axllent/mailpit`):** SMTP/inbox lokal pengembangan (port `1025` / `8025`).

---

## 2. Batasan Database

- **DBMS Wajib:** **PostgreSQL 16** (`postgres:16-alpine` pada `Backend/docker-compose.yml`, port internal `5432` / host `13306`).
- **Koneksi Laravel:** Menggunakan driver `pgsql` (`DB_CONNECTION=pgsql`, ekstensi PHP `pdo_pgsql`).
- **Koneksi FastAPI:** Menggunakan driver asinkron `postgresql+asyncpg`.
- Tidak diperkenankan menggunakan MariaDB/MySQL atau SQLite untuk environment utama proyek ini.

---

## 3. Batasan Keamanan & Password Hashing

- **Algoritma Hashing Wajib:** **Argon2id** secara konsisten di seluruh layanan backend:
  - **Laravel:** Wajib `HASH_DRIVER=argon2id` pada `Backend/src/.env` (didukung `Backend/src/config/hashing.php`).
  - **FastAPI:** Menggunakan `argon2-cffi==23.1.0` (`PasswordHasher()` pada `Backend/fastapi/app/security.py`, yang secara default menggunakan varian Argon2id).
- **Autentikasi API Mobile:** Menggunakan JWT (`HS256`, `PyJWT`).

---

## 4. Batasan Versi Flutter & Dart (`Mobile/`)

- **Versi Flutter:** **`3.24.3`** (channel `stable`, revision `2663184aa79047d0a33a14a3b607954f8fdd8730` pada `Mobile/.metadata`).
- **Versi Dart SDK:** **`^3.5.3`** (`3.5.3` pada `Mobile/pubspec.yaml`).
- **Kompatibilitas Dependency:** Package yang dikunci demi kompatibilitas Flutter `3.24.3` (antara lain `intl: ^0.19.0`, `webview_flutter: 4.8.0`, `pdfx: 2.8.0`, `device_info_plus: 10.1.2`) tidak boleh di-upgrade melampaui versi yang didukung SDK tanpa kesepakatan upgrade Flutter SDK.

---

## 5. Batasan Perangkat & OS Mobile (Android 13+)

- **Minimal OS:** Aplikasi mobile **hanya dapat diakses oleh perangkat Android 13 ke atas (API Level 33+)**.
- **Perangkat Fisik:** Aplikasi hanya berjalan pada **HP Android fisik** (`device_info_plus` memeriksa `isPhysicalDevice`). Platform desktop, web, emulator, serta perangkat Android di bawah **Android 13 (API < 33)** tidak diizinkan mengakses aplikasi.
- **Catatan Implementasi Saat Ini:**
  - Batasan ini sudah diterapkan: `Mobile/android/app/build.gradle` memakai
    `minSdk = 33`, dan `Mobile/lib/main.dart` memeriksa `isPhysicalDevice`
    serta `info.version.sdkInt >= 33` sebelum aplikasi dijalankan.

---

## 6. Batasan Desain UI/UX Mobile

- **Acuan Desain Wajib:** Seluruh tampilan, tata letak, alur layar, dan komponen UI aplikasi mobile **tidak boleh menyimpang** dari mockup high-fidelity di folder [`Mobile/Docs/Mockup/`](Mobile/Docs/Mockup/):
  - `Mobile/Docs/Mockup/Landingpage/` (halaman awal / autentikasi)
  - `Mobile/Docs/Mockup/Siswa/` (antarmuka role Siswa)
  - `Mobile/Docs/Mockup/Guru/` (antarmuka role Guru)
  - `Mobile/Docs/Mockup/Orang tua/` (antarmuka role Orang Tua)
- **Design System & Token:**
  - Gunakan palet warna **coral pastel** yang sudah diturunkan dari mockup pada [`Mobile/lib/core/theme/app_colors.dart`](Mobile/lib/core/theme/app_colors.dart) (antara lain `coral #FF6B4A`, `authCoral #DE7272`, `navy #111C2E`, `background #F4F7FB`, `surface #FFFFFF`), spacing pada [`app_spacing.dart`](Mobile/lib/core/theme/app_spacing.dart), serta tema Material 3 pada [`app_theme.dart`](Mobile/lib/core/theme/app_theme.dart).
  - Tipografi wajib menggunakan font **`PlusJakartaSans`** yang dibundel lokal di `Mobile/assets/fonts/` (tanpa fetch font runtime).
- **Larangan Bundle Mockup:** Folder `Mobile/Docs/` (termasuk `Mockup/`, `Wireframe/`, dan PDF) hanya digunakan sebagai referensi pengembangan dan **dilarang** dimasukkan ke dalam `assets:` di `Mobile/pubspec.yaml` agar tidak memperbesar ukuran APK.

---

## 7. Batasan Build APK Release Mobile

Aturan detail mengenai batas ukuran APK (**≤ 200 MB**), perintah build (`flutter build apk --release --split-per-abi`), pencegahan bloat aset/dependency, serta checklist verifikasi build tetap mengacu pada [`Mobile/Batasan.md`](Mobile/Batasan.md).

---

## 8. Batasan Operasional — Docker & Lingkungan Pengembangan

- **Dilarang menyalakan Docker tanpa perintah user.** Agent/developer tidak boleh menjalankan `docker desktop start`, `docker compose up`, `docker start`, `docker compose restart`, atau recreate container tanpa instruksi eksplisit dari user pada sesi tersebut.
- Bila stack Docker mati, **laporkan kondisinya dan tunggu perintah user**; jangan menyalakannya sendiri.
- Perintah **baca-saja** seperti `docker ps`, `docker compose ps`, dan `docker compose logs` tetap boleh dipakai untuk diagnosis selama tidak mengubah state container.
- Menjalankan tes/perintah di dalam container yang **sudah aktif** (mis. `docker compose exec fastapi pytest`) diperbolehkan karena tidak menyalakan atau mengubah state layanan.
