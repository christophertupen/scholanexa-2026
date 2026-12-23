# Progress Pengerjaan ScholaNexa

Terakhir diperbarui: 23 Desember 2026 (setelah Iterasi 29)
Acuan batasan: `Batasan.md`

## Ringkasan

| Komponen | Capaian |
|---|---|
| Fitur MVP (backend + mobile 3 role) | ±97% |
| Kesiapan rilis | ±52% |
| **Progress keseluruhan** | **±91%** |

## Progress per Area

| No | Area | Progress | Status | Catatan |
|---|---|---|---|---|
| 1 | Backend Laravel + Filament | 95% | Selesai | Admin panel, CRUD, role/permission |
| 2 | API FastAPI REST + GraphQL | 95% | Selesai | ±144 route, query/mutation GraphQL |
| 3 | Database PostgreSQL 16 | 95% | Selesai | Migrasi + seeder, DB test terpisah |
| 4 | Autentikasi & OTP | 98% | Selesai | Login, register+OTP, ganti email, login Google, lupa/reset sandi |
| 5 | Mobile Siswa | 100% | Selesai | Beranda, jadwal, absensi, belajar, nilai, akun, status SPP |
| 6 | Mobile Guru | 100% | Selesai | Beranda, jadwal, absensi + rekap, belajar, nilai, siswa, akun (bantuan & pengaturan) |
| 7 | Mobile Orang Tua | 100% | Selesai | Beranda, anak, tagihan + Midtrans, akun (anak terhubung, bantuan, pengaturan, ganti email) |
| 8 | Pembayaran Midtrans | 80% | Baik | Config + checkout + webhook aman; perlu key sandbox + uji webhook |
| 9 | Batasan perangkat Android 13+ | 100% | Selesai | `minSdk = 33`, cek `sdkInt >= 33`, blokir web/desktop/emulator; 7 tes perangkat |
| 10 | Testing otomatis | 100% | Selesai | Mobile **139** + analyze 0 issue; FastAPI **72 passed** & Laravel **29 passed (201 assertions)**; CI belum ada |
| 11 | UAT HP fisik 3 role | 10% | Belum | Baru uji konektivitas |
| 12 | Build & rilis Android | 30% | Belum | `applicationId` & signing belum final; `google-services.json` tidak wajib untuk `google_sign_in` |
| 13 | Dokumentasi | 98% | Baik | Rencana blackbox/UAT diperbarui untuk registrasi NIS baru; `Laporan_Kerja` (iterasi 7–28), `progress.md`, dan `CATATAN-ALIGNMENT` diperbarui |
| 14 | DevOps & jaringan dev | 92% | Baik | Docker Desktop WSL2; guard bind mount + restart policy untuk cold start; port proxy 8443 aktif |

## Progress per Role

| Role | Modul | Progress |
|---|---|---|
| Siswa | Beranda, Jadwal, Absensi, Belajar, Nilai, Akun, Status SPP | 100% |
| Guru | Beranda, Jadwal, Absensi, Rekap, Belajar, Nilai, Siswa, Akun | 100% |
| Orang Tua | Beranda, Anak, Tagihan, Akun | 100% |

## Status Modul Siswa (Selesai)

| Layar | Cakupan | Status |
|---|---|---|
| Beranda | Sapaan, pengumuman, jadwal hari ini, statistik tugas & nilai, pengingat, status SPP | Selesai |
| Jadwal | Pemilih hari, daftar mata pelajaran, status berlangsung/selesai | Selesai |
| Absensi | Rekap hadir/sakit/izin/alpa, filter bulan, rincian mapel, riwayat catatan | Selesai |
| Belajar | Materi, tugas (kumpul/unggah/nilai), bank soal SNBT kelas 12 | Selesai |
| Nilai | Nilai semester, tugas, dan riwayat | Selesai |
| Akun | Ganti email (OTP), absensi, bank soal, bantuan, pengaturan akun | Selesai |
| Tagihan/SPP | Status tagihan bulan berjalan dan daftar tagihan (hanya baca) | Selesai |

## Status Modul Guru (Selesai)

| Layar | Cakupan | Status |
|---|---|---|
| Beranda | Sapaan, ringkasan kelas, jadwal hari ini, tugas terbaru | Selesai |
| Jadwal | Jadwal mengajar per hari + daftar siswa kelas | Selesai |
| Absensi | Input/ubah absensi per jadwal dan rekap per siswa/bulan | Selesai |
| Belajar | Materi, tugas (buat/ubah/hapus, detail pengumpulan), bank soal + pratinjau PDF | Selesai |
| Nilai | Input/ubah nilai semester dan status kelulusan | Selesai |
| Akun | Profil, ganti email (OTP), Bantuan, Pengaturan Akun | Selesai |

## Status Modul Orang Tua (Selesai)

| Layar | Cakupan | Status |
|---|---|---|
| Beranda | Sapaan, ringkasan anak, jadwal hari ini, rata-rata nilai, status tagihan | Selesai |
| Anak | Daftar anak tertaut, detail jadwal, nilai semester, dan rekap absensi | Selesai |
| Tagihan | Daftar tagihan anak, checkout Midtrans Snap di WebView, status pembayaran | Selesai |
| Akun | Email, anak terhubung, Ganti Email (OTP), Bantuan, Pengaturan Akun, Keluar | Selesai |

## Riwayat Pengerjaan

| Iterasi | Tanggal | Hasil |
|---|---|---|
| 14 | 12 Des 2026 | Penyederhanaan struktur folder mobile |
| 15 | 14 Des 2026 | Tagihan Orang Tua + Midtrans Snap (checkout & webhook) |
| 16 | 14 Des 2026 | **Autentikasi & OTP selesai**: login Google, lupa sandi, reset sandi |
| 17 | 14 Des 2026 | **Modul Siswa selesai**: ganti email, bank soal, bantuan, pengaturan, status SPP |
| 18 | 15 Des 2026 | **Modul Guru selesai**: Bantuan & Pengaturan Akun; aturan Docker di `Batasan.md` |
| 19 | 15 Des 2026 | **Midtrans Orang Tua terhubung aman**: config endpoint, checkout anti-dobel, webhook divalidasi |
| 20 | 15 Des 2026 | **Modul Orang Tua selesai**: akun, anak terhubung, Bantuan, Pengaturan Akun |
| 21 | 15 Des 2026 | **Kepatuhan Android 13+**: `minSdk 33`, cek `sdkInt`, 7 tes perangkat |
| 22 | 15 Des 2026 | **Reset data dummy**: 10 mapel baru, admin awal, 2 calon siswa |
| 23 | 16 Des 2026 | **Rencana blackbox/UAT** disimpan di `Docs/Blackbox_Testing_ScholaNexa.md` |
| 24 | 16 Des 2026 | **Form Jadwal guru disederhanakan**: pilih mapel → kode otomatis → kelas; guru otomatis |
| 25 | 17 Des 2026 | **Registrasi mandiri siswa/orang tua**: biodata lengkap, NIS siswa baru, kelas diisi admin, siswa contoh dihapus, error Google diperbaiki |
| 26 | 17 Des 2026 | **Perbaikan login**: pesan email belum terdaftar + konfigurasi Google dari backend (tanpa build ulang) |
| 27 | 17 Des 2026 | **Perbaikan startup Docker**: guard bind mount WSL2 + restart policy agar container pulih otomatis saat mount kosong pada cold start |
| 28 | 17 Des 2026 | **OTP 4 digit**: backend dan mobile memakai kode OTP 4 digit (registrasi, ganti email, reset sandi) |
| 29 | 23 Des 2026 | **Perbaikan 5 temuan uji pengguna**: tagihan admin/orang tua, unggah tugas guru, perataan teks box, popup galat berpalet aplikasi, hapus opsi Guru saat registrasi |

### Iterasi 16 — detail

- Endpoint baru: `POST /api/auth/google`, `POST /api/auth/forgot-password`,
  `POST /api/auth/reset-password`.
- `app/google_auth.py`: verifikasi ID token Google (tokeninfo, cek `aud` dan
  `email_verified`).
- OTP reset: TTL 300 detik, maksimal 3 percobaan, jeda kirim 60 detik,
  respons generik agar akun tidak bisa ditebak.
- Reset sandi memakai Argon2id dan mencabut seluruh sesi aktif.
- Login Google akun baru wajib `role` + `nis`; akun lama langsung masuk.
- Mobile: validasi kode reset diperketat menjadi 4 digit angka.
- Konfigurasi: `GOOGLE_CLIENT_IDS` di backend dan
  `GOOGLE_SERVER_CLIENT_ID` saat menjalankan mobile.
- Tes baru: 7 tes backend auth + 1 tes widget validasi kode.

### Iterasi 17 — detail

- Menu **Akun** siswa tidak lagi placeholder: Ganti Email (OTP), Bank Soal,
  Bantuan, dan Pengaturan Akun sudah membuka halaman nyata.
- **Status SPP** di beranda menampilkan status tagihan bulan berjalan dan
  membuka halaman daftar tagihan siswa (hanya baca).
- Backend: role `siswa` boleh membaca `GET /api/tagihan` dan
  `/api/tagihan/{id}`, tetapi hanya tagihan miliknya sendiri (403 untuk
  tagihan siswa lain).
- Model `TagihanItem` dipindah ke `lib/shared/models/` agar dipakai bersama
  modul Orang Tua dan Siswa.
- Tes baru: 1 tes otorisasi backend + 3 widget test halaman tagihan siswa;
  tes widget akun diperluas untuk membuka Bantuan dan Ganti Email.

### Iterasi 18 — detail

- Tab **Akun** guru tidak lagi placeholder: **Bantuan** dan **Pengaturan Akun**
  membuka halaman nyata.
- **Bantuan** guru memuat kanal bantuan sekolah dan 5 pertanyaan umum
  (absensi, tugas, penilaian, materi/bank soal, kelas tidak muncul).
- **Pengaturan Akun** menampilkan nama, email, NIP, dan mata pelajaran, serta
  menyediakan atur ulang kata sandi lewat OTP dan info aplikasi.
- Tidak ada perubahan backend; keduanya memakai data `GET /api/auth/me` dan
  profil GraphQL yang sudah ada.
- `Batasan.md` root mendapat **bagian 8**: agent dilarang menyalakan atau
  menjalankan ulang Docker tanpa perintah eksplisit user; perintah baca-saja dan
  `exec` pada container aktif tetap boleh.
- Tes baru: 2 widget test akun guru.

### Iterasi 19 — detail

- Endpoint baru `GET /api/pembayaran/config` (khusus Orang Tua) mengirim
  `enabled`, `client_key` (publik), `is_production`, dan `finish_redirect_url`;
  **server key tidak pernah dikirim ke aplikasi**.
- Checkout memakai ulang transaksi `pending` dengan kumpulan tagihan yang sama
  sehingga tombol bayar yang ditekan dua kali tidak membuat transaksi ganda.
- Webhook menolak notifikasi yang `gross_amount`-nya tidak sama dengan nominal
  transaksi, dan tidak mengubah `paid_at` pada notifikasi settlement berulang.
- Mobile: halaman Tagihan menampilkan pemberitahuan dan menonaktifkan tombol
  bayar saat Midtrans belum dikonfigurasi; pesan setelah pembayaran tidak lagi
  mengklaim "selesai" sebelum webhook.
- WebView pembayaran memblokir skema non-http(s) dan hanya menganggap selesai
  jika host + path sama dengan `finish_redirect_url`; ada keadaan galat dengan
  tombol coba lagi dan label **SANDBOX**.
- Kunci tetap diisi user pada `Backend/.env` (`MIDTRANS_SERVER_KEY`,
  `MIDTRANS_CLIENT_KEY`, `MIDTRANS_IS_PRODUCTION`).

### Iterasi 20 — detail

- Tab **Akun** Orang Tua diselaraskan dengan mockup: email di bawah nama,
  bagian **Anak Terhubung** beserta jumlah terdaftar, dan kartu anak yang
  membuka detail jadwal/nilai/absensi.
- Ikon pensil pada avatar membuka **Pengaturan Akun** (informasi akun, daftar
  anak tertaut, atur ulang kata sandi lewat OTP, info aplikasi).
- **Bantuan** Orang Tua memuat kanal bantuan sekolah dan 6 pertanyaan umum
  (pembayaran, metode, status tertunda, nilai/absensi, penautan anak, ganti
  email); **Ganti Email** memakai alur OTP yang sudah ada.
- Placeholder `'$fitur akan tersedia pada tahap berikutnya.'` dihapus dari tab
  Akun Orang Tua; seluruh tab kini berfungsi.
- Tidak ada perubahan backend. Tes baru: 3 widget test akun Orang Tua.

### Iterasi 21 — detail

- `android/app/build.gradle`: `minSdk` dinaikkan dari **23** ke **33** sehingga
  APK hanya bisa dipasang di Android 13 ke atas.
- `lib/main.dart`: selain `isPhysicalDevice`, kini memeriksa
  `info.version.sdkInt >= 33`; perangkat Android lama diarahkan ke
  `UnsupportedDevicePage`.
- Helper murni `lib/core/utils/device_support.dart` (`perangkatDidukung`)
  memusatkan aturan web/desktop/emulator/API 33 agar mudah diuji tanpa plugin
  native.
- Teks `UnsupportedDevicePage` diperjelas: wajib HP Android fisik **Android 13
  (API 33) atau lebih baru**.
- Tes baru: 6 unit test aturan perangkat + 1 widget test halaman penolakan.
- `flutter analyze`: 0 issue; `flutter test`: **131 passed**.
- Tidak ada perubahan backend. Build APK release belum dijalankan pada iterasi
  ini.

### Iterasi 22 — detail

- **IP Wi-Fi** Windows dicek ulang: **192.168.1.6** (sudah sama dengan
  `AppConfig.lanHost`); port proxy `8443 → 443` aktif dan API terjangkau.
- **Database direset** dengan `migrate:fresh` lalu `DataAwalSeeder`.
  Backup sebelum reset: `/tmp/scholanexa-backup-20261215-123630.sql`.
- Data yang dihapus: seluruh akun demo, guru, orang tua, jadwal, materi, tugas,
  pengumpulan, nilai, absensi, bank soal, tagihan, transaksi, dan biaya sekolah.
- Data yang dipertahankan: role/permission, tahun ajaran, kelas 10-A/11-A/12-A,
  pengaturan website, dua siswa tanpa akun (NIS `2026999001`/`2026999002` —
  kemudian dihapus pada Iterasi 25).
- **10 mata pelajaran** baru: Bahasa Indonesia, Bahasa Inggris, Pendidikan
  Agama, Pendidikan Pancasila, Matematika, Sejarah, PJOK, Informatika, Seni
  Prakarya, dan Mulok.
- Akun admin awal: `admin@scholanexa.test` / `password` (panel web).
- Seeder baru: `DataAwalSeeder` (data minimal) dan `AdminAwalSeeder`.
- Referensi kode mapel lama `IPA-01`/`IPS-01` diganti `PAI-01`/`SEJ-01` agar
  seeder demo lama tetap konsisten bila dipakai lagi.
- Verifikasi: FastAPI **63 passed**, Laravel **26 passed (189 assertions)**,
  `flutter analyze` 0 issue, `flutter test` **131 passed**.

### Iterasi 23 — detail

- **Dokumen blackbox/UAT** disimpan di
  `Docs/Blackbox_Testing_ScholaNexa.md`: prasyarat, penyiapan akun dari nol
  (admin → guru → registrasi siswa/orang tua → data pendukung), 79 kasus
  (BB, AUTH, SIS, GUR, ORT, PAY, SEC, ERR, REL), urutan eksekusi, dan exit
  criteria.
- Kasus disesuaikan dengan data hasil reset: akun demo lama dihapus, 10 mapel
  diverifikasi lewat panel, NIS siswa dibuat baru saat registrasi
  (contoh `2026001`/`2026002`; siswa contoh lama sudah dihapus).
- Catatan risiko ditambahkan: build **release** tidak menerima sertifikat
  self-signed LAN, sehingga UAT LAN memakai build debug atau perlu TLS valid.
- Belum ada perubahan kode aplikasi/backend pada iterasi ini.
- Dokumentasi diselaraskan: `Laporan_Kerja` mendapat bagian 14 (iterasi 7–23),
  `Mobile/CATATAN-ALIGNMENT.md` mendapat bagian 31–32 (iterasi 22–23), dan
  `Backend/Docs/cek_login.sh` diberi catatan kebutuhan data demo.

### Iterasi 24 — detail

- Form **Jadwal** di panel web dirampingkan untuk role guru: **Guru** otomatis
  terisi dari akun yang login (field disembunyikan), urutan field menjadi
  Mata Pelajaran → **Kode Mata Pelajaran** (otomatis, read-only) → Kelas, lalu
  hari/jam/ruang tetap diisi.
- Guru tidak bisa memindahkan kepemilikan jadwal lewat edit; validasi bentrok
  tetap memakai `guru_id` pemilik jadwal.
- Admin/akademik tetap memilih guru dan bisa **menambah mata pelajaran baru**
  langsung dari form Jadwal (`createOptionForm`: kode, nama, deskripsi);
  mapel juga tetap bisa ditambah dari menu Mata Pelajaran.
- Opsi mapel menampilkan format `KODE - Nama`, dan tabel Jadwal menampilkan
  kolom **Kode Mapel**.
- Data 10 mapel tidak diubah; tidak ada perubahan skema/migrasi, FastAPI, atau
  mobile.
- Verifikasi: `JadwalValidationTest` **8 passed**, seluruh Laravel **26 passed
  (189 assertions)**, `pint` 4 file bersih.

### Iterasi 25 — detail

- **Registrasi siswa**: form mobile menambah **Alamat** dan **Nomor Telepon**;
  backend mewajibkan keduanya (`alamat` khusus siswa). NIS baru langsung
  membuat baris `siswa` dengan `kelas_id = NULL`; admin mengisi kelas
  belakangan lewat panel (field kelas di `SiswaResource` kini opsional).
- **Registrasi orang tua**: data diri disimpan ke `orang_tua`; NIS anak wajib
  sudah terdaftar di `siswa` (jika belum: `NIS anak belum terdaftar.`), lalu
  dibuat relasi `siswa_orang_tua` aktif dengan `linked_via = 'nis'`.
- **Klaim ulang**: NIS/email yang pendaftarannya belum terverifikasi
  dibersihkan dan boleh diklaim lagi; NIS yang sudah punya akun terverifikasi
  ditolak.
- **Login Google**: siswa baru boleh memakai NIS baru; orang tua wajib NIS anak
  terdaftar; relasi memakai `linked_via = 'google'`. Mobile menerjemahkan
  error konfigurasi/token Google menjadi pesan yang jelas.
- **Skema**: `siswa.kelas_id` nullable, constraint `linked_via` menerima
  `google`; migrasi baru `2026_12_17_000001_allow_nullable_siswa_kelas_and_google_link.php`
  beserta migrasi awal, serializer, endpoint (tagihan/bank soal/unggah),
  GraphQL, dan mobile disesuaikan agar aman saat kelas kosong.
- **Data contoh**: `SiswaTanpaAkunSeeder`, panggilannya, dan data
  `2026999001`/`2026999002` dihapus (migrasi baru menghapus baris tersebut di
  DB live bila belum diklaim dan tidak punya data turunan).
- **Verifikasi**: `flutter analyze` 0 issue; `flutter test` **135 passed**;
  `python3 -m compileall -q app tests` sukses. `pytest` FastAPI dan test
  Laravel belum dijalankan ulang karena Docker tidak aktif pada lingkungan ini;
  migrasi juga belum diterapkan ke DB live.

### Iterasi 26 — detail

- **Pesan login**: email yang belum terdaftar kini dibalas
  `401` dengan pesan `Maaf, akun Anda tidak terdaftar.`; password salah tetap
  memakai `Email atau password salah.`.
- **Konfigurasi Google**: endpoint publik `GET /api/auth/google/config`
  mengembalikan `enabled` dan `server_client_id` (item pertama
  `GOOGLE_CLIENT_IDS`). Mobile mengambil ID dari endpoint tersebut sehingga
  perubahan ID cukup di `Backend/.env` + recreate container `fastapi`, tanpa
  build ulang `--dart-define`. Define build-time tetap didukung sebagai override.
- **Diagnostik mobile**: bila backend belum mengisi `GOOGLE_CLIENT_IDS`, banner
  menyebut `GOOGLE_CLIENT_IDS`; error `ApiException: 10`/`DEVELOPER_ERROR`
  diarahkan ke ketidakcocokan package/SHA-1 OAuth Android.
- **Verifikasi**: `flutter analyze` 0 issue; `flutter test` **137 passed**;
  compileall FastAPI sukses. `pytest`/Laravel belum dijalankan ulang (Docker
  tidak aktif), sehingga tes backend baru (pesan login + config Google) belum
  dieksekusi. Login Google end-to-end tetap memerlukan Web Client ID +
  Android OAuth client (package `com.example.projek`, SHA-1 debug yang aktif).

### Iterasi 27 — detail

- **Akar masalah**: pada cold start Docker Desktop WSL2, container `fastapi`
  dan `php` sempat dibuat sebelum proxy bind mount WSL siap, sehingga
  `/app` dan `/var/www/html` ter-mount sebagai direktori kosong. `uvicorn`
  gagal dengan `ModuleNotFoundError: No module named 'app'` (container
  `unhealthy`), sedangkan entrypoint PHP mencoba membuat project Laravel baru
  dan akhirnya gagal koneksi DB; `nginx` tidak pernah start karena menunggu
  `fastapi` sehat.
- **Perbaikan**: `restart: unless-stopped` ditambahkan pada service `php`,
  `fastapi`, dan `nginx`. `fastapi` memeriksa `/app/app/main.py` sebelum
  menjalankan `uvicorn` dan keluar bila mount masih kosong; entrypoint PHP
  memeriksa `/var/www/html/artisan` dan tidak lagi membuat project baru saat
  mount kosong. Container akan di-restart otomatis sampai proxy WSL siap.
- **Verifikasi**: `docker compose config -q` valid; `bash -n
  Backend/php/docker-entrypoint.sh` sukses; `git diff --check` bersih;
  `pytest` FastAPI **70 passed**; test Laravel **27 passed (191 assertions)**.
  Stack belum di-recreate oleh agent (sesuai `Batasan.md`); pengguna perlu
  menjalankan `dcu` dari `Backend` agar container lama dibuat ulang dengan
  konfigurasi baru.

### Iterasi 28 — detail

- **OTP 4 digit**: `OTP_CODE_LENGTH = 4` di `Backend/fastapi/app/auth_register.py`
  sehingga kode registrasi, ganti email, dan reset sandi dibuat 4 digit dan
  divalidasi dengan pola `^\d{4}$`; pesan validasi diperbarui menjadi
  `Kode OTP harus 4 digit angka.`
- **Mobile**: `OtpInput.length = 4`, validasi kode reset/ganti email menjadi
  4 digit, `LengthLimitingTextInputFormatter(4)`, teks bantuan dan pesan
  diperbarui, serta tes widget OTP/reset/ganti email disesuaikan.
- **Dokumen & skrip**: `Docs/cek_registrasi.sh`, `Laporan_Kerja`, `PRD_Final`,
  `BRD_Pemob_final`, `Mobile/README.md`, `Mobile/CATATAN-ALIGNMENT.md`, dan
  `progress.md` diperbarui.
- **Verifikasi**: `flutter analyze` 0 issue; `flutter test` **137 passed**;
  `compileall` FastAPI sukses; `bash -n Docs/cek_registrasi.sh` sukses;
  `git diff --check` bersih. `pytest` FastAPI belum dijalankan ulang setelah
  perubahan OTP karena stack Docker berhenti (hasil terakhir sebelumnya:
  **70 passed**).

### Iterasi 29 — detail

- **Tagihan admin & Orang Tua**: form admin `TagihanResource` membatasi
  `periode` ke `YYYY-MM` (7 karakter, regex bulan 01–12, default bulan
  berjalan), jenis default `spp`, status default `belum`; `TagihanService`
  menolak periode tidak valid. Label status mobile diseragamkan menjadi
  `Belum Dibayar`. Halaman beranda Orang Tua/Siswa menginvalidasi provider
  tagihan saat kembali dari background atau berpindah ke tab beranda/tagihan
  sehingga status terbarui otomatis.
- **Unggah tugas guru**: FastAPI menormalkan `deadline`, waktu kumpul, dan
  waktu pembayaran UTC aware ke waktu lokal naive (`to_local_naive`,
  `APP_TZ = Asia/Jakarta`) sebelum disimpan ke kolom PostgreSQL
  `timestamp without time zone`; permintaan `pengumpulan-tugas` role guru
  mewajibkan `file_jawaban`.
- **Perataan teks/font di box**: `TextLeadingDistribution.even` diterapkan
  pada seluruh gaya `textTheme` dan komponen tema (app bar, input, tombol,
  tab, chip, snackbar, dialog) serta komponen kotak tetap: `StatusBadge`,
  banner error auth, OTP input/keypad, bottom nav tiga role, dan opsi peran
  registrasi. Audit sisa gaya inline memastikan teks mewarisi distribusi
  leading rata tengah.
- **Popup notifikasi galat**: komponen baru
  `Mobile/lib/core/widgets/app_error_dialog.dart` (`AppErrorDialog` dan
  `showAppErrorDialog`) memakai palet `AppColors.redSoft`/`red`, pesan tengah
  `textSecondary`, tombol utama coral, aksi sekunder opsional, dan barrier
  navy transparan. Dipakai pada kegagalan aksi dinamis login/daftar/OTP/lupa
  sandi/ganti email, unggah tugas/materi/bank soal/hapus/nilai/absensi guru,
  unggah/unduh/buka berkas siswa, serta checkout/pembayaran Orang Tua.
  Validasi field, error state halaman, dan banner statis email OTP tidak
  ditemukan tetap inline; snackbar sukses dipertahankan.
- **Registrasi tanpa opsi Guru**: pilihan `Guru` beserta handler/info terkait
  dihapus dari `register_page.dart`; tes memastikan teks `Guru` tidak muncul.
- **Tes & verifikasi**: 2 widget test baru untuk palet/pesan/aksi
  `AppErrorDialog`; `flutter analyze` **0 issue**; `flutter test`
  **139 passed**; `pytest` FastAPI **72 passed**; test Laravel
  **29 passed (201 assertions)**; `git diff --check` bersih; APK debug
  berhasil dibangun ulang (`Mobile/build/app/outputs/flutter-apk/app-debug.apk`,
  223 MB, 23 Des 2026 14:46 WIB).

## Penilaian Kesiapan Rilis (±52%)

"Fitur selesai" tidak sama dengan "siap rilis". Angka ini adalah rata-rata
tertimbang kondisi nyata proyek:

| Dimensi | Bobot | Capaian | Kontribusi |
|---|---|---|---|
| Fitur & fungsi 3 role | 25% | 97% | 24,25 |
| Build & signing Android | 25% | 30% | 7,50 |
| Konfigurasi produksi | 20% | 20% | 4,00 |
| Testing otomatis | 15% | 100% | 15,00 |
| UAT perangkat fisik | 15% | 10% | 1,50 |
| **Total** | **100%** | — | **±52%** |

**Yang sudah kuat**
- Seluruh modul Siswa, Guru, dan Orang Tua berfungsi; tidak ada placeholder.
- Autentikasi lengkap (login, register + OTP, ganti email, login Google,
  lupa/reset sandi).
- Midtrans dirancang aman: server key hanya di backend, checkout idempoten,
  webhook diverifikasi signature SHA512 + nominal.
- Batasan Android 13+ sudah ditegakkan di level build (`minSdk 33`) dan runtime
  (`sdkInt >= 33`), termasuk penolakan web/desktop/emulator.
- `flutter analyze` 0 issue dan **139 tes mobile** lulus (setelah Iterasi 29).

**Yang menahan rilis**
- **Build belum layak edar**: `applicationId` masih `com.example.projek`,
  release masih ditandatangani debug, dan APK release belum pernah
  dibangun/diuji (login Google memerlukan OAuth Android yang cocok dengan
  package + SHA-1; `google-services.json` tidak wajib).
- **Konfigurasi produksi belum diisi**: `MIDTRANS_SERVER_KEY`/`CLIENT_KEY`,
  URL webhook publik, serta `GOOGLE_CLIENT_IDS` masih kosong.
- **UAT belum dilakukan** di HP fisik untuk 3 role, termasuk pembayaran
  sandbox end-to-end.
- Belum ada pipeline CI; tes masih dijalankan manual di Docker.
- Operasional dev masih manual: port proxy Windows dan IP LAN dinamis.

Kesiapan akan naik ke **±70–80%** setelah release signing + `applicationId`
final, key produksi diisi, APK release berhasil dibangun, dan UAT 3 role
selesai.

## Sisa Pekerjaan (prioritas)

| Prioritas | Pekerjaan | Dampak |
|---|---|---|
| P0 | UAT 3 role di HP fisik (Siswa, Guru, Orang Tua) | Validasi akhir |
| P0 | Smoke test stack setelah `dcu` (recreate container dengan konfigurasi Iterasi 27) | Validasi startup |
| P0 | Uji login Google + reset sandi dengan akun nyata | Validasi auth end-to-end |
| P1 | Isi key Midtrans + uji webhook sandbox | Pembayaran nyata |
| P1 | `applicationId`, release signing, SHA-1 Google | Rilis Play Store |
| P2 | Commit perubahan yang belum masuk repo | Konsistensi repo |

### Rincian sisa pekerjaan

**A. Wajib untuk validasi fungsional (P0)**
- Jalankan suite `Docs/Blackbox_Testing_ScholaNexa.md`: siapkan akun dari nol
  (bagian 2), lalu eksekusi 79 kasus sesuai urutan.
- UAT di HP Android fisik untuk **3 role**: login, beranda, jadwal, absensi,
  belajar, nilai, tagihan, akun. Untuk LAN dengan sertifikat self-signed,
  gunakan build debug; build release memerlukan TLS valid.
- Uji **login Google** dengan akun Google nyata setelah `GOOGLE_CLIENT_IDS`
  (Web Client ID di `Backend/.env`) dan OAuth Android client (package + SHA-1)
  diisi; mobile mengambil ID dari backend tanpa perlu rebuild.
- Uji **lupa sandi / reset sandi** dengan email nyata sampai OTP diterima.

**B. Pembayaran Midtrans (P1)**
- Isi `MIDTRANS_SERVER_KEY`, `MIDTRANS_CLIENT_KEY`, dan `MIDTRANS_IS_PRODUCTION`
  di `Backend/.env`.
- Daftarkan webhook `https://<domain-publik>/api/pembayaran/webhook` di
  dashboard Midtrans.
- Uji alur sandbox: tagihan `belum` → bayar → status berubah `lunas` setelah
  webhook; uji juga tombol bayar ditekan dua kali (tidak boleh dobel transaksi).

**C. Persiapan rilis Android (P1)**
- Ganti `applicationId = "com.example.projek"` dengan ID final sekolah.
- Buat keystore release + `signingConfig` release (saat ini masih debug).
- Daftarkan SHA-1/SHA-256 rilis di Google Cloud Console (Android OAuth client).
- Build `flutter build apk --release --split-per-abi` dan pastikan APK ≤ 200 MB.
- Sediakan TLS valid untuk build release (sertifikat self-signed LAN hanya
  diterima di mode debug).

**D. Dokumentasi & repo (P2)**
- Commit seluruh perubahan yang masih belum masuk repo.
- ~~Perbarui `Laporan_Kerja` untuk iterasi 7–22~~ — selesai di Iterasi 23
  (ditambahkan bagian 14 untuk iterasi 7–23 dan Iterasi 22–23 di
  `Mobile/CATATAN-ALIGNMENT.md`).
- Perbarui catatan UAT setelah pengujian di HP fisik.

### Blocker saat ini

| Blocker | Dampak | Tindakan |
|---|---|---|
| `MIDTRANS_SERVER_KEY` belum diisi | Pembayaran online belum aktif (tombol bayar disabled) | Isi `Backend/.env` |
| `GOOGLE_CLIENT_IDS` belum diisi | Login Google mengembalikan 503 | Isi Web Client ID OAuth di `Backend/.env` |
| HP fisik + jaringan LAN | UAT dan Midtrans sandbox belum bisa diuji | Siapkan perangkat dan port proxy |

## Verifikasi Terakhir

- `flutter analyze` (3.24.3): **0 issue** (23 Des 2026)
- `flutter test`: **139 passed** (termasuk 2 widget test `AppErrorDialog`, registrasi tanpa opsi Guru, label `Belum Dibayar`, dan tes perangkat Android 13+)
- `pytest` backend (di container `scholanexa_fastapi`): **72 passed** (23 Des 2026)
- Laravel (di container `scholanexa_php`): **29 passed (201 assertions)** (23 Des 2026), termasuk validasi periode tagihan admin
- `git diff --check`: **bersih**
- Batasan Android 13+: **aktif** — `minSdk = 33` di Gradle, `sdkInt >= 33` di `main.dart`, web/desktop/emulator diblokir
- Build APK debug: **sukses** (23 Des 2026 14:46 WIB, 223 MB di `Mobile/build/app/outputs/flutter-apk/app-debug.apk`); build release belum dijalankan
- Docker tidak dinyalakan/direcreate oleh agent; hanya `docker compose exec -T` ke container aktif untuk tes (sesuai `Batasan.md`)
- `GOOGLE_CLIENT_IDS` dan `MIDTRANS_SERVER_KEY` masih kosong; UAT 3 role di HP fisik dan signing release belum dilakukan

## Catatan

- Login Google butuh Web Client ID di `GOOGLE_CLIENT_IDS` (`Backend/.env`) + Android OAuth client (package `com.example.projek`, SHA-1 keystore). Mobile mengambil ID dari `GET /api/auth/google/config`; `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` tetap bisa dipakai sebagai override build-time.
- Midtrans: isi `MIDTRANS_SERVER_KEY` (rahasia) dan `MIDTRANS_CLIENT_KEY`
  (publik) di `Backend/.env`; mobile tidak menyimpan kunci apa pun dan membaca
  status lewat `GET /api/pembayaran/config`.
- Webhook Midtrans: `https://<domain>/api/pembayaran/webhook`, diverifikasi
  dengan signature SHA512 + kecocokan nominal.
- Siswa hanya melihat status tagihan; pembayaran tetap dilakukan Orang Tua.
- IP Wi-Fi Windows saat ini **192.168.1.3** (berubah dari `192.168.1.6`);
  aplikasi memakainya sebagai default. Bila IP berubah, perbarui `lanHost` dan
  build ulang APK debug, atau jalankan dengan
  `--dart-define=API_BASE_URL=https://<ip>:8443`.
- Sesuai `Batasan.md` bagian 8, Docker **tidak boleh dinyalakan** tanpa perintah
  user; laporkan bila stack mati dan tunggu instruksi.
