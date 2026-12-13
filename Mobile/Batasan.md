# Batasan Build APK Release — ScholaNexa Mobile

Dokumen ini menjadi aturan wajib bagi setiap agent/developer saat mengembangkan dan mem-build APK **ScholaNexa Mobile**.

## 1. Batas Ukuran Maksimal
- **Hard Limit APK Release:** Maksimal **200 MB** per file `.apk`.
- Jika hasil build APK release melebihi **200 MB**, proses build dinyatakan **TIDAK LOLOS** dan wajib dioptimasi sebelum diserahkan atau di-commit.

## 2. Aturan Perintah Build
- Selalu gunakan build **release** untuk distribusi atau pengecekan ukuran akhir (bukan `app-debug.apk`):
  ```bash
  flutter build apk --release
  ```
- Jika ukuran mendekati batas 200 MB atau untuk distribusi yang lebih ringan, gunakan split ABI dan/atau pemisahan debug info:
  ```bash
  flutter build apk --release --split-per-abi
  # atau
  flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
  ```
- Setelah build selesai, **wajib** verifikasi ukuran file APK secara langsung:
  ```bash
  ls -lh build/app/outputs/flutter-apk/*.apk
  ```

## 3. Aturan Aset & Dependency (Cegah Bloat)
- **Jangan masukkan folder dokumentasi (`Docs/`), mockup, wireframe, atau file PDF besar** ke dalam daftar `assets:` di `pubspec.yaml`.
- **Kompresi aset media:** Semua gambar/ikon baru wajib dikompresi (prioritaskan format `WebP` / `SVG` / `PNG` terkompresi) sesuai resolusi layar mobile. Jangan menyertakan video offline atau aset mentah berukuran besar di bundle aplikasi.
- **Font:** Gunakan hanya varian font yang benar-benar dipakai di aplikasi (saat ini `assets/fonts/PlusJakartaSans-*.ttf`).
- **Dependency:** Hindari menambah package dengan native binary besar jika tidak dibutuhkan oleh fitur di PRD. Hapus dependency yang tidak lagi digunakan.
- **ProGuard / R8 & Shrink Resources:** Pertahankan konfigurasi minifikasi/resource shrinking pada build release Android (`android/app/build.gradle`) agar kode dan resource yang tidak terpakai ikut terbuang.

## 4. Checklist Wajib Sebelum Menyelesaikan Task Build
1. Jalankan `flutter analyze` dan pastikan tidak ada error/warning baru.
2. Jalankan `flutter test` dan pastikan seluruh test lulus.
3. Jalankan `flutter build apk --release` (atau `--split-per-abi`).
4. Pastikan ukuran setiap file `.apk` output **≤ 200 MB** dan laporkan ukuran pastinya.
