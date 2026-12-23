# ScholaNexa Mobile

Aplikasi mobile akademik ScholaNexa untuk **siswa**, **guru**, dan **orang tua**.

## Status

Tahap **0–7 (fondasi, autentikasi, router, shell siswa, jadwal, ringkasan,
Belajar: materi & tugas, serta shell Guru dan Orang Tua)** selesai:

- Dependency: `dio`, `flutter_riverpod`, `go_router`, `flutter_secure_storage`,
  `intl`, `file_selector`, `open_filex`, `path_provider`, `pdfx`,
  `webview_flutter`, `device_info_plus`.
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
  soal, **pratinjau PDF di dalam aplikasi**, ganti email lewat OTP, serta tab
  **Akun** lengkap (Bantuan dan Pengaturan Akun).
- **Bank Soal** guru dan siswa kelas 12 dapat **dipratinjau langsung** di
  aplikasi (`pdfx`) atau diunduh lalu dibuka dengan aplikasi PDF perangkat.
- **Shell Orang Tua 4 tab** (Beranda, Anak, Tagihan, Akun): ringkasan anak,
  jadwal hari ini, rata-rata nilai, pemilih anak, serta detail jadwal, nilai,
  dan **rekap absensi** per anak.
- **Tab Akun Orang Tua** menampilkan email, daftar anak terhubung (buka detail
  anak), Ganti Email (OTP), Bantuan, Pengaturan Akun (lewat ikon pensil pada
  avatar), dan Keluar.
- **Tagihan Orang Tua** menampilkan tagihan aktif multi-anak, pilih beberapa
  tagihan sekaligus, total pembayaran, rincian biaya, dan riwayat transaksi.
  Pembayaran memakai **Midtrans Snap** di WebView dalam aplikasi; transaksi
  pending dapat dilanjutkan dari kartu tagihan maupun riwayat.

Status SPP/tagihan kini **aktif** dan terhubung ke backend. Autentikasi email +
OTP, login Google, serta lupa/reset kata sandi juga sudah terhubung ke endpoint
FastAPI. Login Google aktif bila backend mengisi `GOOGLE_CLIENT_IDS` dengan
**Web Client ID**; aplikasi mengambil ID tersebut dari
`GET /api/auth/google/config` (define build-time
`--dart-define=GOOGLE_SERVER_CLIENT_ID=...` tetap didukung sebagai override).
Android juga memerlukan OAuth Client ID dengan package `com.example.projek` +
SHA-1 keystore yang dipakai build; `google-services.json` tidak wajib.
Pembayaran online hanya aktif bila `MIDTRANS_SERVER_KEY` diisi di backend.

## Alur autentikasi

1. Splash memulihkan token dari secure storage lalu memanggil `GET /api/auth/me`.
2. Tanpa sesi → `/login`. Sesi valid → beranda sesuai role.
3. Login mengirim `POST /api/auth/login` dan menyimpan JWT + waktu kedaluwarsa.
4. Daftar mengirim `POST /api/auth/register` (siswa mengisi nama, NIS, alamat,
   nomor telepon, email, dan kata sandi; orang tua mengisi nama, NIS anak yang
   sudah terdaftar, nomor telepon, email, dan kata sandi) lalu membuka `/otp`.
   Kelas siswa diatur admin setelah pendaftaran.
5. Kode OTP 4 digit diverifikasi lewat `POST /api/auth/verify-otp`; sukses
   langsung menyimpan sesi dan masuk ke beranda. Kirim ulang memakai
   `POST /api/auth/resend-otp` (jeda 60 detik).
6. **Masuk dengan Google** memakai `google_sign_in`, lalu mengirim ID token ke
   `POST /api/auth/google`. Akun lama langsung masuk; akun baru diminta memilih
   role Siswa/Orang Tua dan mengisi NIS sebelum akun dibuat (siswa boleh NIS
   baru; orang tua wajib NIS anak yang sudah terdaftar).
7. **Lupa kata sandi** mengirim `POST /api/auth/forgot-password`, lalu kode
   4 digit + kata sandi baru dikirim ke `POST /api/auth/reset-password`.
   Setelah berhasil, seluruh sesi lama dicabut dan pengguna kembali ke login.
8. Logout memanggil `POST /api/auth/logout`, lalu selalu membersihkan token.
9. Respons 401 dari endpoint mana pun otomatis mengakhiri sesi.

## Menjalankan

Prasyarat: Flutter 3.24.3 / Dart 3.5.3.

Aplikasi **hanya berjalan di HP Android fisik dengan Android 13 (API 33) atau
lebih baru**. Desktop, web, emulator, dan Android di bawah 13 akan menampilkan
layar "Perangkat Tidak Didukung".

```bash
cd Mobile
flutter pub get
flutter run
```

Base URL API otomatis:

| Platform | Base URL |
|---|---|
| Android (HP fisik) | `https://192.168.1.3:8443` (IP LAN laptop) |
| Desktop / web | `https://localhost` (diblokir saat startup) |

Agar HP bisa menjangkau backend WSL, jalankan sekali di **PowerShell Admin**:

```powershell
$wsl = (wsl hostname -I).Trim().Split(' ')[0]
netsh interface portproxy add v4tov4 `
  listenaddress=0.0.0.0 listenport=8443 `
  connectaddress=$wsl connectport=443

New-NetFirewallRule -DisplayName "ScholaNexa 8443" `
  -Direction Inbound -Protocol TCP -LocalPort 8443 -Action Allow
```

Ulangi perintah `portproxy` setiap WSL di-restart karena IP WSL berubah.
HP dan laptop harus berada di Wi-Fi yang sama. Verifikasi dari HP:

```bash
adb shell curl -sk https://192.168.1.3:8443/api/auth/me
# harus 401, bukan timeout
```

Override IP bila jaringan berubah:

```bash
flutter run --dart-define=API_BASE_URL=https://192.168.1.20:8443
```

Alternatif tanpa Wi-Fi: sambungkan HP lewat USB lalu
`adb reverse tcp:8443 tcp:443` dan jalankan dengan
`--dart-define=API_BASE_URL=https://localhost:8443`.

Sertifikat nginx pengembangan bersifat self-signed. Aplikasi hanya menerima
sertifikat tersebut pada **mode debug** dan hanya untuk host pengembangan
(`localhost`, `127.0.0.1`, `10.0.2.2`, dan IP LAN laptop `192.168.1.3`).

## Akun setelah reset data

Data demo sudah dikosongkan. Yang tersedia hanya akun admin awal; siswa dan
orang tua mendaftar sendiri dari aplikasi mobile dengan NIS baru (kelas siswa
diatur admin lewat panel setelah pendaftaran).

| Role | Email / NIS | Password | Cara masuk |
|---|---|---|---|
| Admin | `admin@scholanexa.test` | `password` | Panel web `/admin` |
| Siswa | NIS baru diisi sendiri saat registrasi | — | Registrasi dari aplikasi mobile |
| Orang tua | NIS anak yang sudah terdaftar | — | Registrasi dari aplikasi mobile |
| Guru | — | — | Buat lewat panel admin |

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
├─ orangtua/                 # shell 4 tab + profil anak/jadwal/nilai/absensi/tagihan
│  ├─ beranda/               # beranda, kartu tagihan sekolah
│  ├─ anak/                  # pemilih anak + detail jadwal/nilai/absensi
│  ├─ tagihan/               # tagihan aktif, riwayat, WebView Midtrans
│  ├─ akun/                  # identitas orang tua + keluar
│  ├─ data/                  # repository REST tagihan
│  ├─ models/                # profil, tagihan, transaksi pembayaran
│  ├─ state/                 # provider profil, jadwal, nilai, tagihan
│  └─ widgets/               # header & kartu statistik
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
flutter test      # 137 test lulus
flutter build apk --release --split-per-abi
```

Build release terakhir (14 Desember 2026): `armeabi-v7a` **18,6 MB**,
`arm64-v8a` **20,9 MB**, `x86_64` **22,0 MB** — masih di bawah batas 200 MB.

Catatan:

- `minSdk` Android disetel ke **33** dan runtime memeriksa
  `info.version.sdkInt >= 33`; aplikasi hanya untuk HP fisik Android 13+.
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
- Tab **Akun** siswa membuka Ganti Email (OTP), Absensi, Bank Soal, Bantuan,
  dan Pengaturan Akun. Kartu **Status SPP** di beranda dan halaman tagihan
  membaca `GET /api/tagihan`; backend membatasi role siswa ke tagihannya
  sendiri dan hanya untuk baca (pembayaran dilakukan Orang Tua).
- Pemanggilan API dari Flutter web memakai middleware CORS FastAPI yang sudah
  tersedia; Android/iOS tidak terpengaruh.
- Tab Tagihan membaca `GET /api/tagihan` (semua halaman) yang sudah dibatasi
  backend ke anak tertaut aktif. Tombol **Bayar Tagihan Sekarang** memanggil
  `POST /api/pembayaran/checkout` dengan `tagihan_ids`; backend membuat satu
  transaksi Snap berisi semua tagihan terpilih. Halaman Snap dibuka lewat
  `webview_flutter`; URL `.../pembayaran/selesai` menutup WebView dan memuat
  ulang tagihan. Status akhir tetap ditentukan webhook Midtrans
  (`POST /api/pembayaran/webhook`), bukan oleh aplikasi.
- `GET /api/pembayaran/config` memberi tahu apakah pembayaran online aktif
  beserta `finish_redirect_url` dan mode sandbox/produksi. **Server key hanya
  berada di backend** (dipakai untuk membuat Snap dan memverifikasi webhook);
  aplikasi tidak pernah menerimanya. Bila pembayaran belum aktif, halaman
  tagihan menampilkan pemberitahuan dan tombol bayar dinonaktifkan.
- WebView pembayaran hanya memuat `http`/`https` (skema seperti `intent://`
  diblokir) dan menganggap pembayaran selesai hanya jika host + path sama
  dengan `finish_redirect_url`, sehingga situs lain tidak bisa memalsukan
  halaman selesai.
- Bila `MIDTRANS_SERVER_KEY` kosong, checkout mengembalikan **503** dengan pesan
  "Pembayaran online belum dikonfigurasi. Hubungi admin sekolah.", sehingga
  tombol bayar menampilkan pesan tersebut alih-alih membuka WebView.
- `intl` tetap `^0.19.0` dan `webview_flutter` dikunci `4.8.0` agar selaras
  dengan Flutter **3.24.3** (SDK yang dipakai proyek).
- `main.dart` memeriksa `device_info_plus`: perangkat harus Android fisik
  dengan `sdkInt >= 33` (Android 13+). Bila tidak, aplikasi menampilkan
  `UnsupportedDevicePage`; widget test tetap berjalan karena memuat
  `ScholaNexaApp` secara langsung tanpa melewati `main()`.
- Port proxy Windows (`8443 → WSL 443`) bersifat sementara: jalankan ulang
  setelah WSL/komputer di-restart, dan pastikan HP berada di Wi-Fi yang sama
  dengan laptop.
- Nama package masih `projek`; penggantian ke `scholanexa` dilakukan sebelum
  rilis agar tidak menyentuh banyak berkas platform.
