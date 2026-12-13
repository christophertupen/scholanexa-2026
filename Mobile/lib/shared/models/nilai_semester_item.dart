import '../../core/utils/json_value.dart';

/// Satu baris nilai semester milik siswa dari `GET /api/nilai-semester`.
class NilaiSemesterItem {
  const NilaiSemesterItem({
    required this.id,
    required this.semester,
    required this.mataPelajaran,
    this.tahunAjaran,
    this.guru,
    this.nilai,
    this.statusLulus,
    this.catatanGuru,
  });

  final int id;
  final String semester;
  final String mataPelajaran;
  final String? tahunAjaran;
  final String? guru;

  /// Nilai 0-100; `null` bila server tidak mengirim angka valid.
  final double? nilai;

  final String? statusLulus;
  final String? catatanGuru;

  factory NilaiSemesterItem.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final tahun = jsonMap(json['tahun_ajaran']);
    final guruMap = jsonMap(json['guru']);

    return NilaiSemesterItem(
      id: jsonInt(json['id']) ?? 0,
      semester: jsonString(json['semester']) ?? '',
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      tahunAjaran: jsonString(tahun?['tahun_ajaran']) ??
          jsonString(json['tahun_ajaran']),
      guru: jsonString(guruMap?['nama']) ?? jsonString(guruMap?['name']),
      nilai: _angka(json['nilai']),
      statusLulus: jsonString(json['status_lulus']),
      catatanGuru: jsonString(json['catatan_guru']),
    );
  }

  String get labelSemester {
    final parts = [
      if (semester.trim().isNotEmpty) semester.trim(),
      if (tahunAjaran != null && tahunAjaran!.trim().isNotEmpty)
        tahunAjaran!.trim(),
    ];

    if (parts.isEmpty) {
      return 'Semester';
    }

    return parts.join(' ');
  }

  bool get isLulus => (statusLulus ?? '').toLowerCase() == 'lulus';

  bool get isTidakLulus {
    final raw = (statusLulus ?? '').toLowerCase();
    return raw == 'tidak_lulus' || raw == 'tidak lulus';
  }

  static double? _angka(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(jsonString(value) ?? '');
  }
}

/// Rata-rata nilai beserta predikat huruf untuk kartu beranda.
class RingkasanNilai {
  const RingkasanNilai({
    required this.rataRata,
    required this.jumlah,
  });

  final double? rataRata;
  final int jumlah;

  factory RingkasanNilai.dari(Iterable<NilaiSemesterItem> items) {
    var total = 0.0;
    var jumlah = 0;

    for (final item in items) {
      final nilai = item.nilai;

      if (nilai != null) {
        total += nilai;
        jumlah++;
      }
    }

    return RingkasanNilai(
      rataRata: jumlah == 0 ? null : total / jumlah,
      jumlah: jumlah,
    );
  }

  /// Predikat sederhana mengikuti ambang nilai rapor yang umum dipakai.
  String get predikat => predikatNilai(rataRata);
}

/// Predikat huruf dari nilai 0-100 dengan ambang A ≥ 85, B ≥ 75, C ≥ 60.
String predikatNilai(double? nilai) {
  if (nilai == null) {
    return '—';
  }

  if (nilai >= 85) {
    return 'A';
  }

  if (nilai >= 75) {
    return 'B';
  }

  if (nilai >= 60) {
    return 'C';
  }

  return 'D';
}
