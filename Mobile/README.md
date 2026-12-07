# ScholaNexa Mobile

Aplikasi mobile akademik ScholaNexa untuk **siswa**, **guru**, dan **orang tua**.

## Status

Tahap **0–6 (fondasi, autentikasi, router, shell siswa, jadwal, ringkasan,
serta Belajar: materi & tugas)** selesai:

- Dependency: `dio`, `flutter_riverpod`, `go_router`, `flutter_secure_storage`,
  `intl`, `file_selector`.
- Font **Plus Jakarta Sans** dibundel di `assets/fonts` (tanpa fetch runtime).
- Design system coral pastel: warna, tipografi, spacing, tombol, input, kartu,
  badge, avatar, section header, empty state, dan loading.
- Infrastruktur: konfigurasi API, klien HTTP + JWT, klien GraphQL, penyimpanan
  token aman, pemetaan error berbahasa Indonesia, validator, dan formatter.
- Autentikasi nyata ke backend: login JWT, registrasi siswa/orang tua, OTP
  email, kirim ulang OTP, logout, pemulihan sesi, dan penanganan token 401.
- Router dengan guard sesi/role. Role `admin` dan `akademik` ditolak di mobile.
- Halaman: splash, login, daftar, verifikasi OTP, lupa sandi (placeholder), dan
  beranda sementara untuk Guru/Orangtua.
- Shell siswa 5 tab (**Beranda, Jadwal, Belajar, Nilai, Akun**) dengan beranda
  sesuai mockup: sapaan, pengumuman, jadwal hari ini dari GraphQL, ringkasan
  layanan, dan tab Akun untuk identitas + keluar.
- **Beranda** kini mengisi **Tugas & PR** dari `/api/tugas` +
  `/api/pengumpulan-tugas` dan **Rata-rata Nilai** dari `/api/nilai-semester`.
- **Tab Jadwal** menampilkan pemilih hari satu pekan, jadwal per hari dari
  GraphQL `jadwal(hari:)`, ruang, guru, status selesai/berlangsung/akan datang,
  pull-to-refresh, serta keadaan loading, kosong, dan gagal.
- **Tab Belajar** berisi sub-tab **Materi** dan **Tugas**, penyaring mata
  pelajaran (chip + bottom sheet), daftar kartu, pull-to-refresh, serta keadaan
  loading, kosong, dan gagal.
- **Detail materi** menampilkan mapel/guru, tanggal unggah, deskripsi, dan nama
  lampiran dari guru.
- **Detail tugas** menampilkan status (Belum Dikumpul, Sudah Dikumpul,
  Terlambat, Dinilai), tenggat, instruksi, lampiran, pemilih berkas, unggah,
  ganti berkas, serta kartu nilai + catatan guru. Pengumpulan pertama dikunci
  setelah tenggat; penggantian berkas masih boleh sampai tugas dinilai.

Tab Nilai masih berupa penanda tahap berikutnya. Status SPP, Absensi, dan Bank
Soal masih placeholder karena akses siswa ke endpoint terkait belum dibuka.
Shell Guru dan Orangtua dikerjakan pada tahap berikutnya.

## Alur autentikasi

1. Splash memulihkan token dari secure storage lalu memanggil `GET /api/auth/me`.
2. Tanpa sesi → `/login`. Sesi valid → beranda sesuai role.
3. Login mengirim `POST /api/auth/login` dan menyimpan JWT + waktu kedaluwarsa.
4. Daftar mengirim `POST /api/auth/register` (wajib NIS) lalu membuka `/otp`.
5. Kode OTP 6 digit diverifikasi lewat `POST /api/auth/verify-otp`; sukses
   langsung menyimpan sesi dan masuk ke beranda. Kirim ulang memakai
   `POST /api/auth/resend-otp` (jeda 60 detik).
6. Logout memanggil `POST /api/auth/logout`, lalu selalu membersihkan token.
7. Respons 401 dari endpoint mana pun otomatis mengakhiri sesi.

Halaman lupa sandi masih berupa petunjuk menghubungi admin karena backend
belum menyediakan endpoint reset password.

## Menjalankan

Prasyarat: Flutter 3.24.3 / Dart 3.5.3.

```bash
cd Mobile
flutter pub get
flutter run
```

Base URL API otomatis:

| Platform | Base URL |
|---|---|
| Android emulator | `https://10.0.2.2` |
| iOS / desktop / web | `https://localhost` |

Override bila perlu:

```bash
flutter run --dart-define=API_BASE_URL=https://scholanexa.test
```

Sertifikat nginx pengembangan bersifat self-signed. Aplikasi hanya menerima
sertifikat tersebut pada **mode debug** dan hanya untuk host lokal
(`localhost`, `127.0.0.1`, `10.0.2.2`).

## Akun demo

| Role | Email | Password |
|---|---|---|
| Guru | `guru1@scholanexa.test` | `password` |
| Siswa | `siswa1@scholanexa.test` | `password` |
| Orang tua | `orangtua1@scholanexa.test` | `password` |

Verifikasi OTP pengembangan dapat dilihat di Mailpit: `http://localhost:8025`.

## Struktur

```
lib/
├─ main.dart                 # ProviderScope + runApp
├─ app.dart                  # MaterialApp, tema, lokalisasi Indonesia
├─ core/
│  ├─ config/                # base URL, timeout, nama perangkat
│  ├─ files/                 # abstraksi pemilih berkas + file_selector
│  ├─ network/               # ApiClient (Dio + Bearer), ApiException, paginasi
│  ├─ storage/               # TokenStorage (secure storage)
│  ├─ theme/                 # warna, spacing, tema Material 3
│  ├─ utils/                 # validator & formatter Indonesia
│  └─ widgets/               # komponen UI bersama
├─ router/                   # GoRouter + aturan guard auth/role
├─ Landingpage/              # splash, login, daftar, OTP, lupa sandi
│  ├─ data/                  # AuthRepository + implementasi API
│  ├─ models/                # sesi, profil, role, hasil registrasi
│  ├─ state/                 # AuthController, AuthState, providers
│  └─ widgets/               # scaffold auth, banner, input & keypad OTP
├─ Siswa/                    # shell 5 tab + beranda + jadwal + belajar siswa
│  ├─ beranda/               # beranda, jadwal hari ini, ringkasan tugas/nilai
│  ├─ jadwal/                # jadwal per hari + pemilih hari
│  ├─ belajar/               # tab materi/tugas, detail materi & tugas
│  ├─ akun/                  # identitas siswa + keluar
│  ├─ data/                  # repository GraphQL jadwal + REST tugas/nilai/belajar
│  ├─ models/                # jadwal, tugas, materi, pengumpulan, nilai
│  ├─ state/                 # provider jadwal, ringkasan, dan belajar
│  └─ widgets/               # navigasi bawah, placeholder tab, visual mapel
├─ Guru/                     # beranda sementara guru
├─ Orangtua/                 # beranda sementara orang tua
└─ dev/
   └─ design_preview_page.dart
```

## Rute

| Rute | Akses |
|---|---|
| `/splash` | publik (pemulihan sesi) |
| `/login`, `/register`, `/otp`, `/forgot-password` | publik |
| `/siswa` | hanya role siswa |
| `/guru` | hanya role guru |
| `/orangtua` | hanya role orang tua |

## Verifikasi

```bash
flutter analyze   # 0 issue
flutter test      # 73 test lulus
flutter build web --release
```

Catatan:

- `flutter_secure_storage` memakai EncryptedSharedPreferences, sehingga
  `minSdk` Android disetel ke **23**.
- Tab Belajar membaca `GET /api/materi`, `GET /api/tugas`, dan
  `GET /api/pengumpulan-tugas` (semua halaman, `per_page` 20). Pengumpulan
  memakai `POST /api/pengumpulan-tugas` lalu
  `POST /api/pengumpulan-tugas/{id}/upload` (multipart `file`); batas unggahan
  mengikuti backend, yaitu **20 MB**.
- Karena backend belum menyediakan route unduh `/api/uploads`, lampiran materi
  dan tugas hanya ditampilkan nama berkasnya.
- Respons login tidak memuat profil lengkap; aplikasi mengambil
  `GET /api/auth/me` setelah login agar `siswa_id`/kelas/NIS tersedia.
- Beranda siswa membaca `POST /api/graphql` (`jadwal(hari:)`),
  `GET /api/tugas`, `GET /api/pengumpulan-tugas`, dan
  `GET /api/nilai-semester`. Nama sekolah pada sapaan dapat diganti lewat
  `--dart-define=SCHOOL_NAME="SMA ..."`.
- Tab Jadwal memakai query GraphQL yang sama dengan beranda sehingga hari yang
  sama hanya diambil sekali.
- Pemanggilan API dari Flutter web memerlukan middleware CORS di FastAPI
  (belum ditambahkan); Android/iOS tidak terpengaruh.
- Nama package masih `projek`; penggantian ke `scholanexa` dilakukan sebelum
  rilis agar tidak menyentuh banyak berkas platform.
