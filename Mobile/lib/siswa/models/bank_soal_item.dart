import '../../core/utils/json_value.dart';

/// Satu paket soal dari `GET /api/bank-soal` (khusus siswa kelas 12).
class BankSoalItem {
  const BankSoalItem({
    required this.id,
    required this.judul,
    required this.mataPelajaran,
    this.deskripsi,
    this.guru,
    this.fileName,
    this.filePath,
    this.createdAt,
  });

  final int id;
  final String judul;
  final String? deskripsi;
  final String mataPelajaran;
  final String? guru;
  final String? fileName;
  final String? filePath;
  final DateTime? createdAt;

  bool get punyaLampiran => filePath?.isNotEmpty == true;

  factory BankSoalItem.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final guru = jsonMap(json['guru']);

    return BankSoalItem(
      id: jsonInt(json['id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Bank soal',
      deskripsi: jsonString(json['deskripsi']),
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      guru: jsonString(guru?['nama']),
      fileName: jsonString(json['file_name']),
      filePath: jsonString(json['file_path']),
      createdAt: jsonDateTime(json['created_at']),
    );
  }
}
