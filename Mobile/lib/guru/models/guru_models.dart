import '../../core/utils/json_value.dart';

/// Mata pelajaran ringkas dari GraphQL maupun REST.
class MataPelajaranGuru {
  const MataPelajaranGuru({
    required this.id,
    required this.nama,
    this.kode = '',
  });

  final int id;
  final String kode;
  final String nama;

  factory MataPelajaranGuru.fromGraphql(Map<String, dynamic> json) {
    return MataPelajaranGuru(
      id: jsonInt(json['id']) ?? 0,
      kode: jsonString(json['kodeMapel']) ?? '',
      nama: jsonString(json['namaMapel']) ?? 'Mata pelajaran',
    );
  }

  factory MataPelajaranGuru.fromJson(Map<String, dynamic> json) {
    return MataPelajaranGuru(
      id: jsonInt(json['id']) ?? 0,
      kode: jsonString(json['kode_mapel']) ?? '',
      nama: jsonString(json['nama_mapel']) ?? 'Mata pelajaran',
    );
  }
}

/// Kelas ringkas.
class KelasGuru {
  const KelasGuru({
    required this.id,
    required this.namaKelas,
    this.tingkat,
  });

  final int id;
  final String namaKelas;
  final int? tingkat;

  factory KelasGuru.fromGraphql(Map<String, dynamic> json) {
    return KelasGuru(
      id: jsonInt(json['id']) ?? 0,
      namaKelas: jsonString(json['namaKelas']) ?? 'Kelas',
      tingkat: jsonInt(json['tingkat']),
    );
  }

  factory KelasGuru.fromJson(Map<String, dynamic> json) {
    return KelasGuru(
      id: jsonInt(json['id']) ?? 0,
      namaKelas: jsonString(json['nama_kelas']) ?? 'Kelas',
      tingkat: jsonInt(json['tingkat']),
    );
  }
}

/// Profil guru login.
class GuruProfil {
  const GuruProfil({
    required this.guruId,
    required this.nip,
    required this.nama,
    this.nomorTelepon,
    this.mataPelajaran = const [],
  });

  final int guruId;
  final String nip;
  final String nama;
  final String? nomorTelepon;
  final List<MataPelajaranGuru> mataPelajaran;

  factory GuruProfil.fromGraphql(Map<String, dynamic> json) {
    return GuruProfil(
      guruId: jsonInt(json['guruId']) ?? 0,
      nip: jsonString(json['nip']) ?? '',
      nama: jsonString(json['nama']) ?? 'Guru',
      nomorTelepon: jsonString(json['nomorTelepon']),
      mataPelajaran: jsonList(json['mataPelajaran'])
          .whereType<Map>()
          .map((row) => MataPelajaranGuru.fromGraphql(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }
}

/// Kelas yang diajar beserta mata pelajarannya.
class KelasDiampuGuru {
  const KelasDiampuGuru({
    required this.kelas,
    required this.mataPelajaran,
  });

  final KelasGuru kelas;
  final List<MataPelajaranGuru> mataPelajaran;

  factory KelasDiampuGuru.fromGraphql(Map<String, dynamic> json) {
    final kelas = jsonMap(json['kelas']);

    return KelasDiampuGuru(
      kelas: kelas == null
          ? const KelasGuru(id: 0, namaKelas: 'Kelas')
          : KelasGuru.fromGraphql(kelas),
      mataPelajaran: jsonList(json['mataPelajaran'])
          .whereType<Map>()
          .map((row) => MataPelajaranGuru.fromGraphql(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }
}

/// Jadwal mengajar guru.
class JadwalGuru {
  const JadwalGuru({
    required this.id,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.kelas,
    required this.mataPelajaran,
    this.ruang,
  });

  final int id;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final String? ruang;
  final KelasGuru kelas;
  final MataPelajaranGuru mataPelajaran;

  factory JadwalGuru.fromGraphql(Map<String, dynamic> json) {
    final kelas = jsonMap(json['kelas']);
    final mapel = jsonMap(json['mataPelajaran']);

    return JadwalGuru(
      id: jsonInt(json['id']) ?? 0,
      hari: jsonString(json['hari']) ?? '',
      jamMulai: _jam(jsonString(json['jamMulai'])),
      jamSelesai: _jam(jsonString(json['jamSelesai'])),
      ruang: jsonString(json['ruang']),
      kelas: kelas == null
          ? const KelasGuru(id: 0, namaKelas: 'Kelas')
          : KelasGuru.fromGraphql(kelas),
      mataPelajaran: mapel == null
          ? const MataPelajaranGuru(id: 0, nama: 'Mata pelajaran')
          : MataPelajaranGuru.fromGraphql(mapel),
    );
  }

  static String _jam(String? value) {
    if (value == null || value.isEmpty) {
      return '';
    }

    return value.length >= 5 ? value.substring(0, 5) : value;
  }
}

/// Siswa ringkas pada kelas yang diajar.
class SiswaRingkasGuru {
  const SiswaRingkasGuru({
    required this.id,
    required this.nis,
    required this.nama,
  });

  final int id;
  final String nis;
  final String nama;

  factory SiswaRingkasGuru.fromGraphql(Map<String, dynamic> json) {
    return SiswaRingkasGuru(
      id: jsonInt(json['id']) ?? 0,
      nis: jsonString(json['nis']) ?? '',
      nama: jsonString(json['nama']) ?? 'Siswa',
    );
  }
}

/// Materi dari `GET /api/materi`.
class MateriGuru {
  const MateriGuru({
    required this.id,
    required this.guruId,
    required this.mataPelajaranId,
    required this.kelasId,
    required this.judul,
    required this.mataPelajaran,
    required this.kelas,
    required this.guru,
    this.deskripsi,
    this.filePath,
    this.fileName,
    this.createdAt,
  });

  final int id;
  final int guruId;
  final int mataPelajaranId;
  final int kelasId;
  final String judul;
  final String? deskripsi;
  final String? filePath;
  final String? fileName;
  final String mataPelajaran;
  final String kelas;
  final String guru;
  final DateTime? createdAt;

  bool get punyaLampiran => filePath?.isNotEmpty == true;

  factory MateriGuru.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final kelas = jsonMap(json['kelas']);
    final guru = jsonMap(json['guru']);

    return MateriGuru(
      id: jsonInt(json['id']) ?? 0,
      guruId: jsonInt(json['guru_id']) ?? 0,
      mataPelajaranId: jsonInt(json['mata_pelajaran_id']) ?? 0,
      kelasId: jsonInt(json['kelas_id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Materi',
      deskripsi: jsonString(json['deskripsi']),
      filePath: jsonString(json['file_path']),
      fileName: jsonString(json['file_name']),
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      kelas: jsonString(kelas?['nama_kelas']) ?? 'Kelas',
      guru: jsonString(guru?['nama']) ?? '',
      createdAt: jsonDateTime(json['created_at']),
    );
  }
}

/// Pengumpulan tugas dari `GET /api/pengumpulan-tugas`.
class PengumpulanGuru {
  const PengumpulanGuru({
    required this.id,
    required this.tugasId,
    required this.siswaId,
    required this.status,
    required this.siswa,
    this.fileJawaban,
    this.fileName,
    this.waktuKumpul,
    this.nilai,
    this.catatanGuru,
  });

  final int id;
  final int tugasId;
  final int siswaId;
  final String status;
  final String siswa;
  final String? fileJawaban;
  final String? fileName;
  final DateTime? waktuKumpul;
  final double? nilai;
  final String? catatanGuru;

  bool get dinilai => status == 'dinilai';
  bool get punyaBerkas => fileJawaban?.isNotEmpty == true;

  factory PengumpulanGuru.fromJson(Map<String, dynamic> json) {
    final siswa = jsonMap(json['siswa']);

    return PengumpulanGuru(
      id: jsonInt(json['id']) ?? 0,
      tugasId: jsonInt(json['tugas_id']) ?? 0,
      siswaId: jsonInt(json['siswa_id']) ?? 0,
      status: jsonString(json['status']) ?? 'dikumpulkan',
      siswa: jsonString(siswa?['nama']) ?? 'Siswa',
      fileJawaban: jsonString(json['file_jawaban']),
      fileName: jsonString(json['file_name']),
      waktuKumpul: jsonDateTime(json['waktu_kumpul']),
      nilai: _angka(json['nilai']),
      catatanGuru: jsonString(json['catatan_guru']),
    );
  }

  static double? _angka(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(jsonString(value) ?? '');
  }
}

/// Tugas dari `GET /api/tugas`.
class TugasGuru {
  const TugasGuru({
    required this.id,
    required this.guruId,
    required this.mataPelajaranId,
    required this.kelasId,
    required this.judul,
    required this.mataPelajaran,
    required this.kelas,
    required this.guru,
    this.deskripsi,
    this.filePath,
    this.fileName,
    this.deadline,
    this.createdAt,
    this.pengumpulan = const [],
  });

  final int id;
  final int guruId;
  final int mataPelajaranId;
  final int kelasId;
  final String judul;
  final String? deskripsi;
  final String? filePath;
  final String? fileName;
  final String mataPelajaran;
  final String kelas;
  final String guru;
  final DateTime? deadline;
  final DateTime? createdAt;
  final List<PengumpulanGuru> pengumpulan;

  bool get punyaLampiran => filePath?.isNotEmpty == true;

  factory TugasGuru.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final kelas = jsonMap(json['kelas']);
    final guru = jsonMap(json['guru']);

    return TugasGuru(
      id: jsonInt(json['id']) ?? 0,
      guruId: jsonInt(json['guru_id']) ?? 0,
      mataPelajaranId: jsonInt(json['mata_pelajaran_id']) ?? 0,
      kelasId: jsonInt(json['kelas_id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Tugas',
      deskripsi: jsonString(json['deskripsi']),
      filePath: jsonString(json['file_path']),
      fileName: jsonString(json['file_name']),
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      kelas: jsonString(kelas?['nama_kelas']) ?? 'Kelas',
      guru: jsonString(guru?['nama']) ?? '',
      deadline: jsonDateTime(json['deadline']),
      createdAt: jsonDateTime(json['created_at']),
      pengumpulan: jsonList(json['pengumpulanTugas'])
          .whereType<Map>()
          .map((row) => PengumpulanGuru.fromJson(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }

  TugasGuru denganPengumpulan(List<PengumpulanGuru> rows) {
    return TugasGuru(
      id: id,
      guruId: guruId,
      mataPelajaranId: mataPelajaranId,
      kelasId: kelasId,
      judul: judul,
      deskripsi: deskripsi,
      filePath: filePath,
      fileName: fileName,
      mataPelajaran: mataPelajaran,
      kelas: kelas,
      guru: guru,
      deadline: deadline,
      createdAt: createdAt,
      pengumpulan: rows,
    );
  }
}

/// Riwayat perubahan nilai.
class RiwayatNilaiGuru {
  const RiwayatNilaiGuru({
    required this.aksi,
    this.createdAt,
    this.perubahan,
  });

  final String aksi;
  final DateTime? createdAt;
  final dynamic perubahan;

  factory RiwayatNilaiGuru.fromJson(Map<String, dynamic> json) {
    return RiwayatNilaiGuru(
      aksi: jsonString(json['aksi']) ?? '',
      createdAt: jsonDateTime(json['created_at']),
      perubahan: json['perubahan'],
    );
  }
}

/// Status kelulusan pada satu baris nilai semester.
enum StatusKelulusanGuru {
  belum(null, 'Belum ditentukan'),
  lulus('lulus', 'Lulus'),
  tidakLulus('tidak_lulus', 'Belum Lulus');

  const StatusKelulusanGuru(this.apiValue, this.label);

  final String? apiValue;
  final String label;

  static StatusKelulusanGuru fromApi(String? value) {
    for (final status in values) {
      if (status.apiValue != null && status.apiValue == value) {
        return status;
      }
    }

    return StatusKelulusanGuru.belum;
  }
}

/// Nilai semester dari `GET /api/nilai-semester`.
class NilaiGuru {
  const NilaiGuru({
    required this.id,
    required this.siswaId,
    required this.mataPelajaranId,
    required this.kelasId,
    required this.tahunAjaranId,
    required this.semester,
    required this.siswa,
    required this.mataPelajaran,
    required this.kelas,
    required this.tahunAjaran,
    this.nilai,
    this.catatanGuru,
    this.statusLulus,
    this.riwayat = const [],
  });

  final int id;
  final int siswaId;
  final int mataPelajaranId;
  final int kelasId;
  final int tahunAjaranId;
  final String semester;
  final String siswa;
  final String mataPelajaran;
  final String kelas;
  final String tahunAjaran;
  final double? nilai;
  final String? catatanGuru;
  final String? statusLulus;
  final List<RiwayatNilaiGuru> riwayat;

  StatusKelulusanGuru get statusKelulusan =>
      StatusKelulusanGuru.fromApi(statusLulus);

  factory NilaiGuru.fromJson(Map<String, dynamic> json) {
    final siswa = jsonMap(json['siswa']);
    final mapel = jsonMap(json['mata_pelajaran']);
    final kelas = jsonMap(json['kelas']);
    final tahun = jsonMap(json['tahun_ajaran']);

    return NilaiGuru(
      id: jsonInt(json['id']) ?? 0,
      siswaId: jsonInt(json['siswa_id']) ?? 0,
      mataPelajaranId: jsonInt(json['mata_pelajaran_id']) ?? 0,
      kelasId: jsonInt(json['kelas_id']) ?? 0,
      tahunAjaranId: jsonInt(json['tahun_ajaran_id']) ?? 0,
      semester: jsonString(json['semester']) ?? '',
      siswa: jsonString(siswa?['nama']) ?? 'Siswa',
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      kelas: jsonString(kelas?['nama_kelas']) ?? 'Kelas',
      tahunAjaran: jsonString(tahun?['tahun_ajaran']) ?? '',
      nilai: _angka(json['nilai']),
      catatanGuru: jsonString(json['catatan_guru']),
      statusLulus: jsonString(json['status_lulus']),
      riwayat: jsonList(json['riwayat'])
          .whereType<Map>()
          .map((row) => RiwayatNilaiGuru.fromJson(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }

  static double? _angka(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(jsonString(value) ?? '');
  }
}

/// Status kehadiran siswa pada absensi.
enum StatusKehadiranGuru {
  hadir('hadir', 'Hadir'),
  sakit('sakit', 'Sakit'),
  izin('izin', 'Izin'),
  alpa('alpa', 'Alpa');

  const StatusKehadiranGuru(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static StatusKehadiranGuru fromApi(String? value) {
    for (final status in values) {
      if (status.apiValue == value) {
        return status;
      }
    }

    return StatusKehadiranGuru.hadir;
  }
}

/// Satu baris absensi yang tersimpan di server.
class AbsensiGuru {
  const AbsensiGuru({
    required this.id,
    required this.jadwalId,
    required this.siswaId,
    required this.tanggal,
    required this.status,
    this.keterangan,
    this.siswa,
  });

  final int id;
  final int jadwalId;
  final int siswaId;
  final DateTime? tanggal;
  final StatusKehadiranGuru status;
  final String? keterangan;
  final String? siswa;

  factory AbsensiGuru.fromJson(Map<String, dynamic> json) {
    final siswa = jsonMap(json['siswa']);

    return AbsensiGuru(
      id: jsonInt(json['id']) ?? 0,
      jadwalId: jsonInt(json['jadwal_id']) ?? 0,
      siswaId: jsonInt(json['siswa_id']) ?? 0,
      tanggal: jsonDateTime(json['tanggal']),
      status: StatusKehadiranGuru.fromApi(jsonString(json['status_kehadiran'])),
      keterangan: jsonString(json['keterangan']),
      siswa: jsonString(siswa?['nama']),
    );
  }
}

/// Item kiriman untuk `POST /api/absensi/bulk`.
class AbsensiItemGuru {
  const AbsensiItemGuru({
    required this.siswaId,
    required this.status,
    this.keterangan,
  });

  final int siswaId;
  final StatusKehadiranGuru status;
  final String? keterangan;

  Map<String, dynamic> toJson() {
    final catatan = keterangan?.trim();

    return {
      'siswa_id': siswaId,
      'status_kehadiran': status.apiValue,
      if (catatan != null && catatan.isNotEmpty) 'keterangan': catatan,
    };
  }
}

/// Bank soal milik guru (persiapan SNBT kelas 12).
class BankSoalGuru {
  const BankSoalGuru({
    required this.id,
    required this.guruId,
    required this.mataPelajaranId,
    required this.judul,
    required this.deskripsi,
    required this.mataPelajaran,
    required this.guru,
    this.filePath,
    this.fileName,
    this.createdAt,
  });

  final int id;
  final int guruId;
  final int mataPelajaranId;
  final String judul;
  final String deskripsi;
  final String mataPelajaran;
  final String guru;
  final String? filePath;
  final String? fileName;
  final DateTime? createdAt;

  bool get punyaLampiran => filePath?.isNotEmpty == true;

  factory BankSoalGuru.fromJson(Map<String, dynamic> json) {
    final mapel = jsonMap(json['mata_pelajaran']);
    final guru = jsonMap(json['guru']);

    return BankSoalGuru(
      id: jsonInt(json['id']) ?? 0,
      guruId: jsonInt(json['guru_id']) ?? 0,
      mataPelajaranId: jsonInt(json['mata_pelajaran_id']) ?? 0,
      judul: jsonString(json['judul']) ?? 'Bank soal',
      deskripsi: jsonString(json['deskripsi']) ?? '',
      mataPelajaran: jsonString(mapel?['nama_mapel']) ?? 'Mata pelajaran',
      guru: jsonString(guru?['nama']) ?? '',
      filePath: jsonString(json['file_path']),
      fileName: jsonString(json['file_name']),
      createdAt: jsonDateTime(json['created_at']),
    );
  }
}

/// Tahun ajaran aktif/pilihan untuk input nilai.
class TahunAjaranGuru {
  const TahunAjaranGuru({
    required this.id,
    required this.tahunAjaran,
    required this.isActive,
  });

  final int id;
  final String tahunAjaran;
  final bool isActive;

  factory TahunAjaranGuru.fromJson(Map<String, dynamic> json) {
    return TahunAjaranGuru(
      id: jsonInt(json['id']) ?? 0,
      tahunAjaran: jsonString(json['tahun_ajaran']) ?? '',
      isActive: jsonBool(json['is_active']) ?? false,
    );
  }
}
