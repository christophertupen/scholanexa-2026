# ScholaNexa Mobile

Aplikasi mobile akademik ScholaNexa untuk **siswa**, **guru**, dan **orang tua**.

## Status

Tahap **0–7 (fondasi, autentikasi, router, shell siswa, jadwal, ringkasan,
Belajar: materi & tugas, serta shell Guru dan Orang Tua)** selesai:

- Dependency: `dio`, `flutter_riverpod`, `go_router`, `flutter_secure_storage`,
  `intl`, `file_selector`, `open_filex`, `path_provider`, `pdfx`.
- Font **Plus Jakarta Sans** dibundel di `assets/fonts` (tanpa fetch runtime).
- Design system coral pastel: warna, tipografi, spacing, tombol, input, kartu,
  badge, avatar, section header, empty state, dan loading.
- Infrastruktur: konfigurasi API, klien HTTP + JWT, klien GraphQL, penyimpanan
  token aman, pemetaan error berbahasa Indonesia, validator, dan formatter.
- Autentikasi nyata ke backend: login JWT, registrasi siswa/orang tua, OTP
  email, kirim ulang OTP, logout, pemulihan sesi, dan penanganan token 401.
- Router dengan guard sesi/role. Role `admin` dan `akademik` ditolak di mobile.
- Halaman: splash, login, daftar, verifikasi OTP, dan lupa sandi.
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
  lampiran dari guru. Lampiran dapat **diunduh dan dibuka** lewat
  `GET /api/uploads/{kategori}/{filename}` + `open_filex`.
- **Detail tugas** menampilkan status (Belum Dikumpul, Sudah Dikumpul,
  Terlambat, Dinilai), tenggat, instruksi, lampiran, pemilih berkas, unggah,
  ganti berkas, serta kartu nilai + catatan guru. Pengumpulan pertama dikunci
  setelah tenggat; penggantian berkas masih boleh sampai tugas dinilai.
- **Tab Nilai** berisi nilai semester (dropdown semester), nilai tugas yang
  sudah dinilai, dan riwayat/rata-rata, lengkap dengan loading, kosong, gagal,
  dan pull-to-refresh.
- **Rekap absensi siswa** dibuka dari pintasan Beranda atau menu Akun: ringkasan
  hadir/sakit/izin/alpa, filter bulan, rincian per mata pelajaran, dan riwayat
  catatan kehadiran.
- **Shell Guru 5 tab** (Beranda, Jadwal, Belajar, Nilai, Akun): ringkasan kelas
  & jadwal hari ini, jadwal per hari, kelola materi + lampiran (tambah/ubah/
  hapus), buat/ubah/hapus tugas, detail pengumpulan, beri nilai + catatan,
  input/ubah nilai semester beserta status kelulusan, daftar siswa per kelas,
  input absensi, **rekap absensi per siswa/per bulan**, unggah/ubah/hapus bank
  soal, **pratinjau PDF di dalam aplikasi**, dan ganti email lewat OTP.
- **Bank Soal** guru dan siswa kelas 12 dapat **dipratinjau langsung** di
  aplikasi (`pdfx`) atau diunduh lalu dibuka dengan aplikasi PDF perangkat.
- **Shell Orang Tua 4 tab** (Beranda, Anak, Tagihan, Akun): ringkasan anak,
  jadwal hari ini, rata-rata nilai, pemilih anak, serta detail jadwal, nilai,
  dan **rekap absensi** per anak, plus placeholder tagihan untuk Iterasi 3.

Status SPP/tagihan masih placeholder karena menjadi cakupan Iterasi 3. Endpoint
backend Google login, lupa sandi, dan reset sandi belum tersedia di FastAPI,
sehingga alurnya belum dapat dipakai end-to-end.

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

Halaman lupa sandi sudah memiliki alur kirim kode dan atur ulang kata sandi di
sisi mobile, tetapi endpoint backend-nya (`/api/auth/forgot-password` dan
`/api/auth/reset-password`) belum tersedia sehingga masih gagal saat dipakai.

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
├─ router/                   # GoRouter + aturan guard auth/role
├─ core/                     # infrastruktur lintas fitur
│  ├─ config/                # base URL, timeout, nama perangkat
│  ├─ files/                 # pemilih/pengunduh/pengambil berkas + pratinjau PDF
│  ├─ network/               # ApiClient (Dio + Bearer), ApiException, paginasi
│  ├─ storage/               # TokenStorage (secure storage)
│  ├─ theme/                 # warna, spacing, tema Material 3
│  ├─ utils/                 # validator, formatter, pembaca JSON
│  └─ widgets/               # komponen UI generik
├─ shared/                   # model & komponen yang dipakai lintas role
│  ├─ absensi/               # model absensi + tampilan rekap kehadiran
│  ├─ models/                # jadwal, nilai semester, profil pengguna
│  └─ widgets/               # tombol unduh lampiran
├─ auth/                     # splash, login, daftar, OTP, lupa sandi
│  ├─ data/                  # AuthRepository + implementasi API
│  ├─ models/                # sesi, hasil registrasi
│  ├─ pages/                 # login, register, OTP, splash, ganti email
│  ├─ state/                 # AuthController, AuthState, providers
│  └─ widgets/               # scaffold auth, banner, input & keypad OTP
├─ siswa/                    # shell 5 tab + beranda + jadwal + belajar siswa
│  ├─ beranda/               # beranda, jadwal hari ini, ringkasan tugas/nilai
│  ├─ jadwal/                # jadwal per hari + pemilih hari
│  ├─ belajar/               # tab materi/tugas, detail materi & tugas
│  ├─ nilai/                 # nilai semester, tugas dinilai, riwayat
│  ├─ absensi/               # rekap kehadiran siswa
│  ├─ akun/                  # identitas siswa + pintasan + keluar
│  ├─ data/                  # repository GraphQL/REST
│  ├─ models/                # tugas, materi, pengumpulan, bank soal
│  ├─ state/                 # provider jadwal, ringkasan, belajar, absensi
│  └─ widgets/               # navigasi bawah, visual mapel
├─ guru/                     # shell 5 tab + data GraphQL/REST + halaman inti
├─ orangtua/                 # shell 4 tab + data profil anak/jadwal/nilai/absensi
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
flutter test      # 107 test lulus
flutter build apk --release --split-per-abi
```

Build release terakhir (12 Desember 2026): `armeabi-v7a` **18,3 MB**,
`arm64-v8a` **20,6 MB**, `x86_64` **21,6 MB** — masih di bawah batas 200 MB.

Catatan:

- `flutter_secure_storage` memakai EncryptedSharedPreferences, sehingga
  `minSdk` Android disetel ke **23**.
- Tab Belajar membaca `GET /api/materi`, `GET /api/tugas`, dan
  `GET /api/pengumpulan-tugas` (semua halaman, `per_page` 20). Pengumpulan
  memakai `POST /api/pengumpulan-tugas` lalu
  `POST /api/pengumpulan-tugas/{id}/upload` (multipart `file`); batas unggahan
  mengikuti backend, yaitu **20 MB**.
- Rekap absensi membaca seluruh halaman
  `GET /api/absensi?jadwal_id=...` untuk Guru, lalu menghitung
  hadir/sakit/izin/alpa per siswa. Filter periode memakai bulan yang tersedia
  pada data. Siswa membaca `GET /api/absensi` tanpa filter (backend membatasi
  ke dirinya), sedangkan Orang Tua mengirim `siswa_id` anak yang sedang dibuka.
- Ubah/hapus materi, tugas, dan bank soal memakai `PATCH`/`DELETE` pada resource
  yang sama. Bila guru memilih berkas baru, unggahan dilakukan ke
  `POST /api/{resource}/{id}/upload` setelah metadata tersimpan.
- Pratinjau PDF bank soal mengunduh byte dari endpoint upload yang sama dengan
  unduhan, lalu merender dengan `pdfx`. Bila renderer platform tidak tersedia,
  pengguna diarahkan membuka berkas dengan aplikasi PDF perangkat.
- Respons login tidak memuat profil lengkap; aplikasi mengambil
  `GET /api/auth/me` setelah login agar `siswa_id`/kelas/NIS tersedia.
- Beranda siswa membaca `POST /api/graphql` (`jadwal(hari:)`),
  `GET /api/tugas`, `GET /api/pengumpulan-tugas`, dan
  `GET /api/nilai-semester`. Nama sekolah pada sapaan dapat diganti lewat
  `--dart-define=SCHOOL_NAME="SMA ..."`.
- Tab Jadwal memakai query GraphQL yang sama dengan beranda sehingga hari yang
  sama hanya diambil sekali.
- Pemanggilan API dari Flutter web memakai middleware CORS FastAPI yang sudah
  tersedia; Android/iOS tidak terpengaruh.
- Nama package masih `projek`; penggantian ke `scholanexa` dilakukan sebelum
  rilis agar tidak menyentuh banyak berkas platform.
