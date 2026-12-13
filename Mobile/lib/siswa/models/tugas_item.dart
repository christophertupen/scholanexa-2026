import '../../core/utils/json_value.dart';
import '../../shared/models/nilai_semester_item.dart';

/// Pengumpulan tugas milik siswa dari `GET /api/pengumpulan-tugas`.
class PengumpulanItem {
  const PengumpulanItem({
    required this.id,
    required this.tugasId,
    required this.status,
    this.fileName,
    this.fileJawaban,
    this.waktuKumpul,
    this.nilai,
    this.catatanGuru,
    this.dinilaiOleh,
    this.dinilaiAt,
  });

  final int id;
  final int tugasId;

  /// `dikumpulkan`, `terlambat`, atau `dinilai`.
  final String status;

  final String? fileName;
  final String? fileJawaban;
  final DateTime? waktuKumpul;
  final double? nilai;
  final String? catatanGuru;
  final String? dinilaiOleh;
  final DateTime? dinilaiAt;

  bool get dinilai => status == 'dinilai';
  String get predikat => predikatNilai(nilai);

  factory PengumpulanItem.fromJson(Map<String, dynamic> json) {
    final penilai = jsonMap(json['dinilaiOleh']);

    return PengumpulanItem(
      id: jsonInt(json['id']) ?? 0,
      tugasId: jsonInt(json['tugas_id']) ?? 0,
      status: jsonString(json['status']) ?? 'dikumpulkan',
      fileName: jsonString(json['file_name']),
      fileJawaban: jsonString(json['file_jawaban']),
      waktuKumpul: jsonDateTime(json['waktu_kumpul']),
      nilai: _angka(json['nilai']),
      catatanGuru: jsonString(json['catatan_guru']),
      dinilaiOleh: jsonString(penilai?['name']),
      dinilaiAt: jsonDateTime(json['dinilai_at']),
    );
  }

  static double? _angka(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(jsonString(value) ?? '');
  }
}

enum StatusTugas { belumDikumpul, sudahDikumpul, terlambat, dinilai }

/// Status tugas berdasarkan pengumpulan siswa dan tenggat waktu.
StatusTugas statusTugas({
  required PengumpulanItem? pengumpulan,
  required DateTime? deadline,
  DateTime? sekarang,
}) {
  if (pengumpulan != null) {
    return switch (pengumpulan.status) {
      'dinilai' => StatusTugas.dinilai,
      'terlambat' => StatusTugas.terlambat,
      _ => StatusTugas.sudahDikumpul,
    };
  }

  if (deadline != null && (sekarang ?? DateTime.now()).isAfter(deadline)) {
    return StatusTugas.terlambat;
  }

  return StatusTugas.belumDikumpul;
}

/// Satu tugas kelas dari `GET /api/tugas`, digabung dengan pengumpulan siswa.
class TugasItem {
  const TugasItem({
    required this.id,
    required this.judul,
    required this.mataPelajaran,
    required this.guru,
    this.deskripsi,
    this.fileName,
    this.filePath,
    this.deadline,
    this.createdAt,
    this.pengumpulan,
  });

  final int id;
  final String judul;
  final String? deskripsi;
  final String mataPelajaran;
  final String guru;
  final String? fileName;
  final String? filePath;
  final DateTime? deadline;
  final DateTime? createdAt;
  final PengumpulanItem? pengumpulan;

  bool get punyaLampiran =>
      fileName != null && fileName!.isNotEmpty ||
      filePath != null && filePath!.isNotEmpty;

  bool get punyaPengumpulan => pengumpulan != null;

  StatusTugas status({DateTime? sekarang}) => statusTugas(
        pengumpulan: pengumpulan,
        deadline: deadline,
        sekarang: sekarang,
      );

  /// Pengumpulan ditutup bila belum pernah mengumpulkan dan tenggat lewat.
  bool terkunci({DateTime? sekarang}) =>
      pengumpulan == null &&
      status(sekarang: sekarang) == StatusTugas.terlambat;

  TugasItem denganPengumpulan(PengumpulanItem? item) {
    return TugasItem(
      id: id,
      judul: judul,
      deskripsi: deskripsi,
      mataPelajaran: mataPelajaran,
      guru: guru,
      fileName: fileName,
      filePath: filePath,
      deadline: deadline,
      createdAt: createdAt,
      pengumpulan: item,
    );
  }

  factory TugasItem.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final guru = jsonMap(json['guru']);
    final rows = jsonList(json['pengumpulanTugas']);

    PengumpulanItem? pengumpulan;

    if (rows.isNotEmpty) {
      final row = jsonMap(rows.first);

      if (row != null) {
        pengumpulan = PengumpulanItem.fromJson(row);
      }
    }

    return TugasItem(
      id: jsonInt(json['id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Tugas',
      deskripsi: jsonString(json['deskripsi']),
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      guru: jsonString(guru?['nama']) ?? '',
      fileName: jsonString(json['file_name']),
      filePath: jsonString(json['file_path']),
      deadline: jsonDateTime(json['deadline']),
      createdAt: jsonDateTime(json['created_at']),
      pengumpulan: pengumpulan,
    );
  }
}
