import '../../core/utils/json_value.dart';

/// Status kehadiran pada satu catatan absensi.
enum StatusKehadiran {
  hadir('hadir', 'Hadir'),
  sakit('sakit', 'Sakit'),
  izin('izin', 'Izin'),
  alpa('alpa', 'Alpa');

  const StatusKehadiran(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static StatusKehadiran fromApi(String? value) {
    return StatusKehadiran.values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => StatusKehadiran.alpa,
    );
  }
}

/// Satu catatan absensi siswa yang dilengkapi informasi jadwal.
///
/// Dipakai modul Siswa dan Orang Tua; backend mengirim relasi `jadwal`
/// (mata pelajaran + kelas) dan `guru` pada `GET /api/absensi`.
class AbsensiItem {
  const AbsensiItem({
    required this.id,
    required this.jadwalId,
    required this.siswaId,
    required this.status,
    this.tanggal,
    this.keterangan,
    this.mataPelajaran,
    this.kelas,
    this.guru,
    this.jamMulai,
    this.jamSelesai,
    this.ruang,
  });

  final int id;
  final int jadwalId;
  final int siswaId;
  final StatusKehadiran status;
  final DateTime? tanggal;
  final String? keterangan;
  final String? mataPelajaran;
  final String? kelas;
  final String? guru;
  final String? jamMulai;
  final String? jamSelesai;
  final String? ruang;

  String get namaMapel => mataPelajaran?.trim().isNotEmpty == true
      ? mataPelajaran!
      : 'Mata pelajaran';

  factory AbsensiItem.fromJson(Map<String, dynamic> json) {
    final jadwal = jsonMap(json['jadwal']);
    final mapel = jsonMap(jadwal?['mata_pelajaran']);
    final kelas = jsonMap(jadwal?['kelas']);
    final guru = jsonMap(json['guru']);

    return AbsensiItem(
      id: jsonInt(json['id']) ?? 0,
      jadwalId: jsonInt(json['jadwal_id']) ?? 0,
      siswaId: jsonInt(json['siswa_id']) ?? 0,
      status: StatusKehadiran.fromApi(jsonString(json['status_kehadiran'])),
      tanggal: jsonDateTime(json['tanggal']),
      keterangan: jsonString(json['keterangan']),
      mataPelajaran: jsonString(mapel?['nama_mapel']),
      kelas: jsonString(kelas?['nama_kelas']),
      guru: jsonString(guru?['nama']),
      jamMulai: jsonString(jadwal?['jam_mulai']),
      jamSelesai: jsonString(jadwal?['jam_selesai']),
      ruang: jsonString(jadwal?['ruang']),
    );
  }
}

/// Ringkasan kehadiran satu mata pelajaran.
class RekapMapel {
  const RekapMapel({
    required this.mataPelajaran,
    required this.jumlah,
    required this.total,
  });

  final String mataPelajaran;
  final Map<StatusKehadiran, int> jumlah;
  final int total;

  int get hadir => jumlah[StatusKehadiran.hadir] ?? 0;

  int get persen => total == 0 ? 0 : ((hadir / total) * 100).round();
}

/// Hasil perhitungan kehadiran dari sekumpulan catatan absensi.
class RekapKehadiran {
  const RekapKehadiran({
    required this.jumlah,
    required this.total,
    required this.pertemuan,
    required this.perMapel,
  });

  final Map<StatusKehadiran, int> jumlah;
  final int total;
  final int pertemuan;
  final List<RekapMapel> perMapel;

  int get hadir => jumlah[StatusKehadiran.hadir] ?? 0;

  int get persen => total == 0 ? 0 : ((hadir / total) * 100).round();

  factory RekapKehadiran.dari(Iterable<AbsensiItem> rows) {
    final jumlah = <StatusKehadiran, int>{
      for (final status in StatusKehadiran.values) status: 0,
    };
    final tanggal = <String>{};
    final perMapel = <String, List<AbsensiItem>>{};

    var total = 0;

    for (final row in rows) {
      jumlah[row.status] = (jumlah[row.status] ?? 0) + 1;
      total++;

      final tanggalRow = row.tanggal;

      if (tanggalRow != null) {
        tanggal.add(
          '${tanggalRow.year}-${tanggalRow.month}-${tanggalRow.day}',
        );
      }

      perMapel.putIfAbsent(row.namaMapel, () => []).add(row);
    }

    final ringkasanMapel = perMapel.entries.map((entry) {
      final nilai = <StatusKehadiran, int>{
        for (final status in StatusKehadiran.values) status: 0,
      };

      for (final row in entry.value) {
        nilai[row.status] = (nilai[row.status] ?? 0) + 1;
      }

      return RekapMapel(
        mataPelajaran: entry.key,
        jumlah: nilai,
        total: entry.value.length,
      );
    }).toList(growable: false)
      ..sort((a, b) => a.mataPelajaran.compareTo(b.mataPelajaran));

    return RekapKehadiran(
      jumlah: jumlah,
      total: total,
      pertemuan: tanggal.length,
      perMapel: ringkasanMapel,
    );
  }
}

/// Kunci bulan `yyyy-MM` untuk penyaringan periode.
String kunciBulan(DateTime value) {
  final bulan = value.month.toString().padLeft(2, '0');

  return '${value.year}-$bulan';
}

/// Daftar bulan yang memiliki catatan absensi, diurutkan terbaru lebih dulu.
List<DateTime> bulanTersediaAbsensi(Iterable<AbsensiItem> rows) {
  final bulan = <String, DateTime>{};

  for (final row in rows) {
    final tanggal = row.tanggal;

    if (tanggal == null) {
      continue;
    }

    bulan[kunciBulan(tanggal)] = DateTime(tanggal.year, tanggal.month);
  }

  return bulan.values.toList(growable: false)..sort((a, b) => b.compareTo(a));
}
