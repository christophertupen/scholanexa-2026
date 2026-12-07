/// Satu baris jadwal pelajaran dari GraphQL `/api/graphql`.
class JadwalItem {
  const JadwalItem({
    required this.id,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.mataPelajaran,
    required this.guru,
    this.ruang,
  });

  final int id;
  final String hari;

  /// Format `HH:mm`.
  final String jamMulai;

  /// Format `HH:mm`.
  final String jamSelesai;

  final String? ruang;
  final String mataPelajaran;
  final String guru;

  factory JadwalItem.fromGraphql(Map<String, dynamic> json) {
    final mapel = json['mataPelajaran'];
    final guru = json['guru'];

    return JadwalItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      hari: json['hari']?.toString() ?? '',
      jamMulai: _jam(json['jamMulai']?.toString()),
      jamSelesai: _jam(json['jamSelesai']?.toString()),
      ruang: json['ruang']?.toString(),
      mataPelajaran: mapel is Map
          ? mapel['namaMapel']?.toString() ?? 'Mata pelajaran'
          : 'Mata pelajaran',
      guru: guru is Map ? guru['nama']?.toString() ?? '' : '',
    );
  }

  /// Server mengirim `HH:mm:ss`; tampilan hanya membutuhkan `HH:mm`.
  static String _jam(String? value) {
    if (value == null || value.isEmpty) {
      return '';
    }

    return value.length >= 5 ? value.substring(0, 5) : value;
  }
}

enum StatusJadwal { selesai, berlangsung, akanDatang }

/// Menentukan status satu mata pelajaran terhadap waktu perangkat.
StatusJadwal statusJadwal({
  required String jamMulai,
  required String jamSelesai,
  DateTime? sekarang,
}) {
  final mulai = _menit(jamMulai);
  final selesai = _menit(jamSelesai);
  final now = sekarang ?? DateTime.now();
  final current = now.hour * 60 + now.minute;

  if (mulai == null || selesai == null) {
    return StatusJadwal.akanDatang;
  }

  if (current >= selesai) {
    return StatusJadwal.selesai;
  }

  if (current >= mulai) {
    return StatusJadwal.berlangsung;
  }

  return StatusJadwal.akanDatang;
}

int? _menit(String value) {
  final parts = value.split(':');

  if (parts.length < 2) {
    return null;
  }

  final jam = int.tryParse(parts[0]);
  final menit = int.tryParse(parts[1]);

  if (jam == null || menit == null) {
    return null;
  }

  return jam * 60 + menit;
}

const List<String> _namaHari = [
  'senin',
  'selasa',
  'rabu',
  'kamis',
  'jumat',
  'sabtu',
  'minggu',
];

/// Nama hari huruf kecil sesuai kontrak GraphQL (`senin` ... `minggu`).
String namaHariIndonesia(DateTime date) => _namaHari[date.weekday - 1];
