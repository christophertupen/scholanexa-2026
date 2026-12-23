# Blackbox Testing & UAT — ScholaNexa Mobile

Dokumen ini berisi rencana pengujian blackbox dan UAT aplikasi mobile
ScholaNexa untuk tiga role: **Siswa**, **Guru**, dan **Orang Tua**.

- **Status dokumen:** siap dieksekusi (belum dijalankan).
- **Tanggal disusun:** 15 Desember 2026, disesuaikan 17 Desember 2026.
- **Hanya untuk:** HP Android fisik, **Android 13+ (API 33+)**.
- **Data:** database sudah direset; akun demo lama sudah tidak ada. Akun uji
  dibuat ulang dari nol (bagian 2).

---

## 1. Prasyarat lingkungan

| Item | Kebutuhan |
|---|---|
| Perangkat | HP Android fisik, Android 13 atau lebih baru |
| Aplikasi | Build terbaru. Untuk LAN dengan sertifikat self-signed gunakan **build debug** (lihat catatan TLS di bagian 6) |
| Backend | Docker Desktop aktif, seluruh container `scholanexa` berjalan |
| Jaringan | HP dan laptop di Wi-Fi yang sama |
| Port proxy Windows | `8443 → 443` (WSL) |
| API LAN | `https://192.168.1.3:8443/api` |
| Panel admin | `https://192.168.1.3:8443/admin/login` |
| Mailpit (OTP) | `http://localhost:8025` (dibuka dari laptop) |
| Midtrans | Sandbox, `MIDTRANS_SERVER_KEY`/`CLIENT_KEY` terisi untuk kasus PAY |
| Google OAuth | `GOOGLE_CLIENT_IDS` (Web Client ID) di `Backend/.env` + Android OAuth client dengan package `com.example.projek` dan SHA-1 keystore (opsional untuk kasus AUTH-13/14). `google-services.json` tidak wajib |

### Cek cepat sebelum mulai

```bash
docker compose ps
curl -sk -o /dev/null -w "%{http_code}\n" https://192.168.1.3:8443/api/docs   # harus 200
curl -sk -o /dev/null -w "%{http_code}\n" https://192.168.1.3:8443/admin/login # harus 200
```

Jika IP Wi-Fi berubah, cek ulang dengan `ipconfig` di Windows lalu sesuaikan
port proxy atau jalankan aplikasi dengan
`--dart-define=API_BASE_URL=https://<ip>:8443`.

---

## 2. Penyiapan akun & data uji dari nol

Data awal yang tersisa setelah reset: role, 2 tahun ajaran, kelas
`10-A`/`11-A`/`12-A`, **10 mata pelajaran**, pengaturan website, dan 1 akun
admin. Tidak ada siswa contoh; siswa dan orang tua mendaftar sendiri dari
aplikasi mobile.

### 2.1 Admin (sudah ada)

| Role | Email | Password |
|---|---|---|
| Admin | `admin@scholanexa.test` | `password` |

Masuk lewat panel web, bukan lewat aplikasi mobile.

### 2.2 Buat akun guru lewat panel admin

Di menu **Guru → Tambah**, buat dua guru agar isolasi data antar-guru bisa
diuji:

| Nama | NIP | Email | Password | Mapel |
|---|---|---|---|---|
| Guru UAT Satu | `199900000000000001` | `guru.uat1@scholanexa.test` | `password` | Matematika, Informatika |
| Guru UAT Dua | `199900000000000002` | `guru.uat2@scholanexa.test` | `password` | Sejarah, Bahasa Indonesia |

### 2.3 Daftarkan siswa lewat aplikasi

Di layar registrasi aplikasi pilih role **Siswa**, isi seluruh biodata, dan
gunakan NIS baru:

| NIS | Nama | Email | Password | Alamat | Nomor Telepon |
|---|---|---|---|---|---|
| `2026001` | Rizky Maulana | `siswa.uat1@scholanexa.test` | `password` | Jl. Contoh No. 1 | `081200000001` |
| `2026002` | Sari Wulandari | `siswa.uat2@scholanexa.test` | `password` | Jl. Contoh No. 2 | `081200000002` |

Ambil kode OTP dari Mailpit lalu verifikasi. Setelah verifikasi, data siswa
langsung tercatat di tabel `siswa` dengan **kelas masih kosong**.

### 2.4 Atur kelas siswa lewat panel admin

Masuk panel admin → **Data Master → Siswa**, buka Rizky Maulana dan Sari
Wulandari, lalu pilih kelas **10-A** dan simpan. Kelas wajib diatur sebelum
membuat jadwal, tagihan, atau menguji fitur akademik yang membutuhkan kelas.

### 2.5 Daftarkan orang tua lewat aplikasi

Di layar registrasi pilih role **Orang Tua**, isi data diri sendiri, lalu
masukkan NIS anak yang **sudah terdaftar** (dari langkah 2.3):

| NIS anak | Nama | Email | Password | Nomor Telepon |
|---|---|---|---|---|
| `2026001` | Orang Tua Rizky | `ortu.uat1@scholanexa.test` | `password` | `081200000011` |
| `2026002` | Orang Tua Sari | `ortu.uat2@scholanexa.test` | `password` | `081200000012` |

Jika NIS anak belum terdaftar, registrasi harus ditolak dengan pesan
`NIS anak belum terdaftar.`

### 2.6 Data pendukung untuk UAT

Buat lewat panel admin sebelum kasus Guru/Orang Tua/Pembayaran:

1. **Jadwal** untuk kelas `10-A`:
   - Senin 07:00–08:30, Matematika, Guru UAT Satu, R-101.
   - Selasa 07:00–08:30, Sejarah, Guru UAT Dua, R-101.
2. **Materi** dan **Tugas** minimal satu per guru (boleh dibuat langsung dari
   aplikasi mobile guru saat pengujian).
3. **Tagihan** untuk Rizky Maulana: SPP, periode berjalan, nominal mis.
   `250000`, status `belum`, jatuh tempo mendatang.
4. **Biaya sekolah** (opsional): SPP tingkat 10.

### 2.7 Verifikasi data awal

- Panel admin **Mata Pelajaran** menampilkan **10** mapel:
  Bahasa Indonesia, Bahasa Inggris, Pendidikan Agama, Pendidikan Pancasila,
  Matematika, Sejarah, PJOK, Informatika, Seni Prakarya, Mulok.
- Tidak ada akun demo lama (`siswa1@`, `guru1@`, `orangtua1@`) — login harus
  gagal (401).
- Tidak ada siswa contoh `2026999001`/`2026999002` di tabel `siswa`.

---

## 3. Format eksekusi

| Kolom | Isi |
|---|---|
| ID | Kode kasus |
| P | P0 = wajib, P1 = penting, P2 = tambahan |
| Hasil | `PASS` / `FAIL` / `BLOCKED` (isi saat eksekusi) |
| Bukti | Nomor screenshot/video/log |

**Kriteria lulus (exit criteria):**

- 100% kasus **P0** berstatus PASS.
- Tidak ada bug **Critical** yang terbuka.
- Tidak ada transaksi pembayaran ganda dan tidak ada klaim lunas tanpa webhook
  valid.
- Tidak ada crash, kehilangan data, atau kebocoran data antar-role.
- Sesi dan token lama tidak dapat dipakai setelah logout/reset sandi.

---

## 4. Kasus uji

### A. Instalasi & batasan perangkat

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| BB-01 | Pasang APK di HP fisik Android 13+, buka aplikasi | Terpasang, splash muncul, lanjut ke login | P0 | |
| BB-02 | Coba pasang di Android 12 | Instalasi ditolak (`minSdk 33`) | P0 | |
| BB-03 | Jalankan di emulator Android 13+ | Muncul halaman **Perangkat Tidak Didukung**, tidak bisa login | P0 | |
| BB-04 | Jalankan versi web/desktop | Muncul halaman perangkat tidak didukung | P1 | |
| BB-05 | Buka aplikasi tanpa sesi | Splash → login | P0 | |
| BB-06 | Login, tutup paksa aplikasi, buka lagi | Sesi tetap ada, langsung ke beranda role | P1 | |
| BB-07 | Logout, tutup aplikasi, buka lagi | Kembali ke login, token lama tidak dipakai | P0 | |

### B. Autentikasi & OTP

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| AUTH-01 | Login `siswa.uat1@scholanexa.test` / `password` | Masuk beranda Siswa | P0 | |
| AUTH-02 | Login `guru.uat1@scholanexa.test` / `password` | Masuk beranda Guru | P0 | |
| AUTH-03 | Login `ortu.uat1@scholanexa.test` / `password` | Masuk beranda Orang Tua | P0 | |
| AUTH-04 | Login password salah | Pesan “Email atau password salah”, tetap di login | P0 | |
| AUTH-04b | Login email yang belum terdaftar | Pesan “Maaf, akun Anda tidak terdaftar.”, tetap di login | P0 | |
| AUTH-05 | Email kosong/format salah, password < 8 karakter | Validasi muncul, tidak ada request login | P1 | |
| AUTH-06 | Login `admin@scholanexa.test` di mobile | Ditolak (akun panel web), tidak masuk beranda | P0 | |
| AUTH-07 | Registrasi siswa baru dengan NIS baru (mis. `2026001`), isi nama, alamat, nomor telepon, email unik, ambil OTP di Mailpit, verifikasi | Akun aktif, bisa login; data siswa tercatat dan kelas masih kosong | P0 | |
| AUTH-08 | Registrasi dengan email sudah terdaftar / NIS siswa sudah berakun terverifikasi / alamat atau nomor telepon kosong / registrasi orang tua dengan NIS anak belum terdaftar | Pesan error jelas, akun tidak dibuat | P1 | |
| AUTH-09 | Masukkan OTP salah berulang | Dibatasi/terkunci, OTP tidak bisa dipakai lagi | P0 | |
| AUTH-10 | Kirim ulang OTP sebelum jeda berakhir | Ditolak/di-disable dengan pesan jeda | P1 | |
| AUTH-11 | Lupa sandi email terdaftar → OTP → sandi baru | Sandi lama gagal, sandi baru berhasil, sesi lama tercabut | P0 | |
| AUTH-12 | Lupa sandi email tidak terdaftar | Respons generik, tidak membocorkan keberadaan email | P1 | |
| AUTH-13 | Login Google saat konfigurasi kosong | Aplikasi menampilkan pesan konfigurasi server/Google yang jelas, tidak crash | P1 | |
| AUTH-14 | Login Google saat dikonfigurasi (`GOOGLE_CLIENT_IDS` + OAuth Android cocok package/SHA-1) | Akun lama langsung masuk; akun baru siswa boleh memakai NIS baru, akun baru orang tua wajib NIS anak yang sudah terdaftar | P1 | |
| AUTH-15 | Pakai token kedaluwarsa/dicabut | Kembali ke login, token dibersihkan | P0 | |

### C. Modul Siswa

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| SIS-01 | Buka beranda siswa UAT | Nama, NIS/kelas, jadwal hari ini, tugas, rata-rata nilai, status SPP tampil | P0 | |
| SIS-02 | Tab Jadwal, ganti hari | Jadwal berubah sesuai hari; status berlangsung/selesai benar | P0 | |
| SIS-03 | Beranda → Absensi, ganti bulan | Ringkasan hadir/sakit/izin/alpa dan rincian mapel berubah | P1 | |
| SIS-04 | Tab Belajar → Materi → detail → unduh lampiran | Detail tampil; lampiran terunduh/terbuka | P1 | |
| SIS-05 | Tab Belajar → Tugas → unggah file < 20 MB | Status berubah **Sudah Dikumpul**, file tersimpan | P0 | |
| SIS-06 | Unggah file > 20 MB | Ditolak dengan pesan, status tidak berubah | P1 | |
| SIS-07 | Buka tugas yang lewat tenggat | Tombol kumpul terkunci, label **Terlambat** | P1 | |
| SIS-08 | Tab Nilai, ganti semester | Nilai semester, nilai tugas, rata-rata sesuai | P1 | |
| SIS-09 | Tab Belajar → Bank Soal → pratinjau PDF | PDF tampil di aplikasi; kelas tanpa bank soal melihat keadaan kosong | P1 | |
| SIS-10 | Tab Akun → Ganti Email / Bantuan / Pengaturan | Halaman terbuka dan berfungsi | P1 | |
| SIS-11 | Buka kartu Status SPP di beranda | Hanya baca; tidak ada tombol bayar | P0 | |

### D. Modul Guru

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| GUR-01 | Login `guru.uat1`, buka beranda | Ringkasan kelas dan jadwal hari ini tampil | P0 | |
| GUR-02 | Tab Jadwal, ganti hari, buka kelas | Daftar mapel dan siswa kelas tampil | P0 | |
| GUR-03 | Dari jadwal buka Absensi, ubah status siswa, simpan | Absensi tersimpan dan rekap berubah | P0 | |
| GUR-04 | Tab Belajar → buat materi + lampiran, edit, hapus | Perubahan tersimpan; data hilang setelah hapus | P0 | |
| GUR-05 | Tab Belajar → buat tugas, edit tenggat, hapus | Tugas muncul di akun siswa yang sesuai | P0 | |
| GUR-06 | Buka pengumpulan tugas, beri nilai + catatan | Siswa melihat nilai dan catatan | P0 | |
| GUR-07 | Tab Nilai → input/ubah nilai semester | Nilai dan status kelulusan berubah | P1 | |
| GUR-08 | Tab Belajar → Bank Soal: unggah, pratinjau PDF, hapus | PDF tampil; data terhapus | P1 | |
| GUR-09 | Buka daftar siswa kelas yang diampu | Hanya siswa kelas yang diampu | P1 | |
| GUR-10 | Tab Akun → Bantuan / Pengaturan / Ganti Email | Semua halaman berfungsi | P1 | |
| GUR-11 | Login `guru.uat2`, cek jadwal/kelas `guru.uat1` | Tidak terlihat; tidak ada menu admin | P0 | |

### E. Modul Orang Tua

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| ORT-01 | Login `ortu.uat1`, buka beranda | Ringkasan anak, jadwal, rata-rata nilai, status tagihan tampil | P0 | |
| ORT-02 | Tab Anak → detail → Jadwal / Nilai / Absensi | Data milik Rizky saja dan sesuai | P0 | |
| ORT-03 | Tab Tagihan | Hanya tagihan anak tertaut; rincian biaya benar | P0 | |
| ORT-04 | Pilih dua tagihan sekaligus (bila ada) | Total pembayaran = jumlah nominal; bisa dibatalkan | P0 | |
| ORT-05 | Buka tagihan saat `MIDTRANS_SERVER_KEY` kosong | Banner “belum aktif”; tombol bayar disabled | P0 | |
| ORT-06 | Buka Riwayat Transaksi / lanjutkan transaksi pending | Riwayat tampil; transaksi pending bisa dilanjutkan | P1 | |
| ORT-07 | Tab Akun → anak terhubung, Bantuan, Pengaturan, Ganti Email, Logout | Semua berfungsi | P1 | |
| ORT-08 | Login `ortu.uat2`, cek anak/tagihan `ortu.uat1` | Tidak terlihat sama sekali | P0 | |

### F. Pembayaran Midtrans (sandbox)

Prasyarat: `MIDTRANS_SERVER_KEY`, `MIDTRANS_CLIENT_KEY`,
`MIDTRANS_IS_PRODUCTION=false`, dan tagihan Rizky berstatus `belum`.

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| PAY-01 | Tekan **Bayar Tagihan Sekarang** | Transaksi pending dibuat, WebView Snap terbuka | P0 | |
| PAY-02 | Tutup/back dari WebView sebelum bayar | Status tetap pending; tidak ada klaim “lunas” | P0 | |
| PAY-03 | Bayar sandbox (VA/QRIS), kembali ke aplikasi | WebView tertutup; setelah webhook tagihan menjadi **lunas** | P0 | |
| PAY-04 | Tekan bayar dua kali cepat | Hanya satu transaksi pending untuk tagihan yang sama | P0 | |
| PAY-05 | Kirim notifikasi settlement dua kali | `paid_at` tidak berubah; tidak dobel lunas | P1 | |
| PAY-06 | Kirim webhook dengan `gross_amount` salah | Ditolak; tagihan tidak berubah | P1 | |
| PAY-07 | Kirim webhook dengan signature salah | Ditolak 403 | P1 | |
| PAY-08 | Buka URL finish dari domain/path lain | Tidak dianggap selesai | P1 | |

### G. Otorisasi & keamanan

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| SEC-01 | Sebagai siswa, akses tagihan siswa lain lewat API | 403 / hanya tagihan sendiri | P0 | |
| SEC-02 | Sebagai orang tua, checkout tagihan anak lain | Ditolak | P0 | |
| SEC-03 | Sebagai guru, ubah absensi jadwal guru lain | Ditolak | P0 | |
| SEC-04 | Akses `/api/pembayaran/config` sebagai non-orang tua | Ditolak; respons tidak memuat server key | P0 | |
| SEC-05 | Siswa mencoba membuka rute `/guru` atau `/orangtua` | Dialihkan/ditolak | P0 | |
| SEC-06 | Cek APK/log untuk string server key Midtrans | Tidak ditemukan | P0 | |

### H. Ketahanan & UX

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| ERR-01 | Mode pesawat saat membuka beranda | Pesan gagal + tombol coba lagi, tidak crash | P1 | |
| ERR-02 | Matikan backend, buka layar data | Pesan ramah, bukan stack trace | P1 | |
| ERR-03 | Jaringan lambat | Loading tampil, tidak menggantung selamanya | P1 | |
| ERR-04 | Pull-to-refresh setelah jaringan pulih | Data termuat kembali | P1 | |
| ERR-05 | Layar 360×640 dan font diperbesar | Tidak ada overflow/teks terpotong | P1 | |
| ERR-06 | Tekan back berkali-kali di tiap layar | Tidak crash, kembali wajar | P2 | |

### I. Build & rilis

| ID | Langkah | Ekspektasi | P | Hasil |
|---|---|---|---|---|
| REL-01 | Install APK release terbaru di Android 13+ | Berhasil, tanpa debug banner | P0 | |
| REL-02 | Cek ukuran APK per ABI | ≤ 200 MB | P1 | |
| REL-03 | Cek versi aplikasi di Pengaturan Akun | Versi dan nama sekolah benar | P2 | |
| REL-04 | Setelah signing final, cek package & sertifikat | `applicationId` final, bukan `com.example.projek` | P0 | |
| REL-05 | Panel admin: cek daftar Mata Pelajaran | Tepat 10 mapel sesuai daftar | P1 | |
| REL-06 | Panel admin: cek akun demo lama tidak ada | Login demo lama 401 | P2 | |

---

## 5. Urutan eksekusi yang disarankan

1. **Penyiapan** — bagian 2 (admin → guru → registrasi siswa → atur kelas →
   registrasi orang tua → data).
2. **BB + AUTH** — pastikan aplikasi bisa dipasang dan login.
3. **SIS + GUR + ORT** — uji tiap role, catat bug.
4. **SEC** — pastikan data antar-role tidak bocor.
5. **PAY** — hanya setelah key sandbox terisi.
6. **ERR + REL** — uji ketahanan dan build final.

---

## 6. Catatan blocker & risiko

1. **TLS self-signed vs build release.** Nginx pengembangan memakai sertifikat
   self-signed. Aplikasi hanya menerima sertifikat itu pada **mode debug** dan
   hanya untuk host pengembangan (`localhost`, `127.0.0.1`, `10.0.2.2`,
   `192.168.1.3`). Build **release** tidak akan percaya sertifikat tersebut.
   Untuk UAT LAN gunakan build debug (mis. `flutter run --debug` atau
   `flutter build apk --debug`); untuk menguji build release dengan jaringan,
   sediakan TLS valid (domain + sertifikat) atau pasang CA dev di perangkat.
2. **APK release belum layak edar.** `applicationId` masih
   `com.example.projek` dan release masih ditandatangani debug. Bangun ulang
   APK release setelah signing final; APK lama (14 Des) dibuat sebelum
   `minSdk 33`.
3. **Midtrans & Google belum bisa diuji** sampai key/ID klien diisi di
   `Backend/.env` (server key tidak pernah masuk aplikasi). Untuk Google:
   isi `GOOGLE_CLIENT_IDS` dengan **Web Client ID**, daftarkan Android OAuth
   client dengan package `com.example.projek` + SHA-1 keystore, lalu buat
   ulang container `fastapi` agar env baru terbaca (`docker compose up -d fastapi`).
   Mobile mengambil ID tersebut dari `GET /api/auth/google/config`; build ulang
   tidak diperlukan selama hanya ID backend yang berubah.
4. **Docker Desktop harus aktif** untuk reset/verifikasi backend; jangan
   menyalakan/menjalankan ulang Docker tanpa persetujuan pengguna.
5. **`Backend/Docs/cek_login.sh` memerlukan data demo.** Setelah reset,
   jalankan `php artisan db:seed --class=DatabaseSeeder` lebih dulu bila ingin
   memakai skrip itu.
