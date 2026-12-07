import '../../Landingpage/models/json_value.dart';

/// Satu materi kelas dari `GET /api/materi`.
class MateriItem {
  const MateriItem({
    required this.id,
    required this.judul,
    required this.mataPelajaran,
    required this.guru,
    this.deskripsi,
    this.fileName,
    this.filePath,
    this.createdAt,
  });

  final int id;
  final String judul;
  final String? deskripsi;
  final String mataPelajaran;
  final String guru;
  final String? fileName;
  final String? filePath;
  final DateTime? createdAt;

  bool get punyaLampiran =>
      fileName != null && fileName!.isNotEmpty ||
      filePath != null && filePath!.isNotEmpty;

  factory MateriItem.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final guru = jsonMap(json['guru']);

    return MateriItem(
      id: jsonInt(json['id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Materi',
      deskripsi: jsonString(json['deskripsi']),
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      guru: jsonString(guru?['nama']) ?? '',
      fileName: jsonString(json['file_name']),
      filePath: jsonString(json['file_path']),
      createdAt: jsonDateTime(json['created_at']),
    );
  }
}
