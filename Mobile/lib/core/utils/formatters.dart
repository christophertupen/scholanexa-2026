import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static final NumberFormat _angka = NumberFormat('#,##0.##', 'id_ID');

  static String rupiah(num value) => _rupiah.format(value);

  static String angka(num value) => _angka.format(value);

  static String nilai(num? value) {
    if (value == null) {
      return '—';
    }

    return _angka.format(value);
  }

  static String tanggal(DateTime value) =>
      DateFormat('d MMMM yyyy', 'id_ID').format(value);

  static String tanggalLengkap(DateTime value) =>
      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(value);

  static String tanggalPendek(DateTime value) =>
      DateFormat('d MMM yyyy', 'id_ID').format(value);

  static String bulanTahun(DateTime value) =>
      DateFormat('MMMM yyyy', 'id_ID').format(value);

  static String jam(DateTime value) => DateFormat('HH:mm').format(value);

  static String jamRentang(DateTime mulai, DateTime selesai) =>
      '${jam(mulai)} - ${jam(selesai)}';

  static String namaHari(DateTime value) =>
      DateFormat('EEEE', 'id_ID').format(value);

  /// Singkatan hari untuk chip pemilih jadwal, mis. `SEN`.
  static const List<String> _hariSingkat = [
    'SEN',
    'SEL',
    'RAB',
    'KAM',
    'JUM',
    'SAB',
    'MIN',
  ];

  static String hariSingkat(DateTime value) => _hariSingkat[value.weekday - 1];

  /// Tahun ajaran berjalan; pergantian tahun ajaran dimulai Juli.
  static String tahunAjaran(DateTime value) {
    final mulai = value.month >= 7 ? value.year : value.year - 1;

    return '$mulai/${mulai + 1}';
  }

  /// Minggu ke berapa dalam bulan berjalan (1-5).
  static int mingguKe(DateTime value) => ((value.day - 1) ~/ 7) + 1;

  /// Semester berjalan: Juli–Desember ganjil, Januari–Juni genap.
  static String semesterAkademik(DateTime value) =>
      value.month >= 7 ? 'Ganjil' : 'Genap';

  /// Apakah dua waktu jatuh pada tanggal kalender yang sama.
  static bool hariSama(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Jam dengan pemisah titik, mengikuti gaya mockup (`23.59`).
  static String jamTitik(DateTime value) => DateFormat('HH.mm').format(value);

  /// Ukuran berkas ringkas, mis. `850 KB` atau `2,4 MB`.
  static String ukuranBerkas(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);

      return '${mb.replaceAll('.', ',')} MB';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).round()} KB';
    }

    return '$bytes B';
  }

  static String inisial(String nama) {
    final parts = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
