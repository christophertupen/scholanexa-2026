import 'dart:typed_data';

/// Berkas yang dipilih pengguna untuk diunggah.
class BerkasTerpilih {
  const BerkasTerpilih({
    required this.nama,
    required this.bytes,
  });

  final String nama;
  final Uint8List bytes;

  int get ukuran => bytes.length;

  String get ekstensi {
    final titik = nama.lastIndexOf('.');

    if (titik <= 0 || titik == nama.length - 1) {
      return '';
    }

    return nama.substring(titik + 1).toLowerCase();
  }
}

/// Abstraksi pemilih berkas agar halaman mudah diuji tanpa plugin platform.
abstract interface class PemilihBerkas {
  Future<BerkasTerpilih?> pilih();
}

/// Ekstensi yang diterima backend (`app/uploads.py`).
const Set<String> ekstensiBerkasDiizinkan = {
  'pdf',
  'doc',
  'docx',
  'xls',
  'xlsx',
  'ppt',
  'pptx',
  'txt',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'zip',
  'rar',
};

/// Batas ukuran berkas di backend: 20 MB.
const int batasUkuranBerkas = 20 * 1024 * 1024;

/// Memeriksa berkas sebelum dikirim; `null` berarti valid.
String? periksaBerkas(BerkasTerpilih berkas) {
  if (berkas.bytes.isEmpty) {
    return 'Berkas kosong tidak dapat diunggah.';
  }

  if (!ekstensiBerkasDiizinkan.contains(berkas.ekstensi)) {
    return 'Format berkas tidak didukung. Gunakan PDF, dokumen, gambar, atau arsip.';
  }

  if (berkas.ukuran > batasUkuranBerkas) {
    return 'Ukuran berkas maksimal 20 MB.';
  }

  return null;
}
