import 'package:dio/dio.dart';

import '../../core/utils/json_value.dart';
import '../../core/files/berkas_picker.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/api_pagination.dart';
import '../../core/network/gql_client.dart';
import '../models/guru_models.dart';

/// Kontrak data Guru agar halaman mudah diuji dengan repository palsu.
abstract interface class GuruRepository {
  Future<GuruProfil> profil();

  Future<List<KelasDiampuGuru>> kelasDiampu();

  Future<List<JadwalGuru>> jadwal({String? hari});

  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId);

  Future<List<AbsensiGuru>> absensi({
    required int jadwalId,
    required DateTime tanggal,
  });

  /// Seluruh riwayat absensi satu jadwal untuk halaman rekap.
  Future<List<AbsensiGuru>> riwayatAbsensi({required int jadwalId});

  Future<List<AbsensiGuru>> simpanAbsensiBulk({
    required int jadwalId,
    required DateTime tanggal,
    required List<AbsensiItemGuru> items,
  });

  Future<List<BankSoalGuru>> bankSoal();

  Future<BankSoalGuru> buatBankSoal({
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<BankSoalGuru> ubahBankSoal({
    required int bankSoalId,
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<void> hapusBankSoal(int bankSoalId);

  Future<List<MateriGuru>> materi();

  Future<MateriGuru> buatMateri({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<MateriGuru> ubahMateri({
    required int materiId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<void> hapusMateri(int materiId);

  Future<List<TugasGuru>> tugas();

  Future<TugasGuru> detailTugas(int tugasId);

  Future<TugasGuru> buatTugas({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<TugasGuru> ubahTugas({
    required int tugasId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    BerkasTerpilih? berkas,
  });

  Future<void> hapusTugas(int tugasId);

  Future<List<PengumpulanGuru>> pengumpulan({int? tugasId});

  Future<PengumpulanGuru> nilaiTugas({
    required int pengumpulanId,
    required double nilai,
    String? catatan,
  });

  Future<List<NilaiGuru>> nilaiSemester();

  Future<NilaiGuru> simpanNilai({
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  });

  Future<NilaiGuru> ubahNilai({
    required int nilaiId,
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  });

  Future<List<TahunAjaranGuru>> tahunAjaran();
}

/// Implementasi GraphQL + REST untuk seluruh kebutuhan UI Guru.
class ApiGuruRepository implements GuruRepository {
  ApiGuruRepository(this._api, this._gql);

  final ApiClient _api;
  final GqlClient _gql;

  static const String _profilQuery = r'''
query ProfilGuru {
  guruSaya {
    guruId
    nip
    nama
    nomorTelepon
    mataPelajaran { id kodeMapel namaMapel }
  }
}
''';

  static const String _kelasQuery = r'''
query KelasDiampu {
  kelasDiampu {
    kelas { id namaKelas tingkat }
    mataPelajaran { id kodeMapel namaMapel }
  }
}
''';

  static const String _jadwalQuery = r'''
query JadwalGuru($hari: String) {
  jadwal(hari: $hari) {
    id
    hari
    jamMulai
    jamSelesai
    ruang
    kelas { id namaKelas }
    mataPelajaran { id namaMapel }
  }
}
''';

  static const String _siswaQuery = r'''
query SiswaPerKelas($kelasId: Int!) {
  siswaPerKelas(kelasId: $kelasId) { id nis nama }
}
''';

  @override
  Future<GuruProfil> profil() async {
    final data = await _gql.query(_profilQuery);
    final row = jsonMap(data['guruSaya']);

    if (row == null) {
      throw const ApiException(message: 'Profil guru tidak ditemukan.');
    }

    return GuruProfil.fromGraphql(row);
  }

  @override
  Future<List<KelasDiampuGuru>> kelasDiampu() async {
    final data = await _gql.query(_kelasQuery);

    return jsonList(data['kelasDiampu'])
        .whereType<Map>()
        .map((row) => KelasDiampuGuru.fromGraphql(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }

  @override
  Future<List<JadwalGuru>> jadwal({String? hari}) async {
    final data = await _gql.query(
      _jadwalQuery,
      variables: {if (hari != null) 'hari': hari},
    );

    return jsonList(data['jadwal'])
        .whereType<Map>()
        .map((row) => JadwalGuru.fromGraphql(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }

  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async {
    final data = await _gql.query(
      _siswaQuery,
      variables: {'kelasId': kelasId},
    );

    return jsonList(data['siswaPerKelas'])
        .whereType<Map>()
        .map((row) => SiswaRingkasGuru.fromGraphql(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }

  @override
  Future<List<AbsensiGuru>> absensi({
    required int jadwalId,
    required DateTime tanggal,
  }) async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/absensi',
      query: {
        'jadwal_id': jadwalId,
        'tanggal': _tanggalApi(tanggal),
      },
    );

    return rows.map(AbsensiGuru.fromJson).toList(growable: false);
  }

  @override
  Future<List<AbsensiGuru>> riwayatAbsensi({required int jadwalId}) async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/absensi',
      query: {'jadwal_id': jadwalId},
      batasHalaman: 100,
    );

    return rows.map(AbsensiGuru.fromJson).toList(growable: false);
  }

  @override
  Future<List<AbsensiGuru>> simpanAbsensiBulk({
    required int jadwalId,
    required DateTime tanggal,
    required List<AbsensiItemGuru> items,
  }) async {
    final rows = await _api.postList(
      '/api/absensi/bulk',
      data: {
        'jadwal_id': jadwalId,
        'tanggal': _tanggalApi(tanggal),
        'items': items.map((item) => item.toJson()).toList(growable: false),
      },
    );

    return rows
        .whereType<Map>()
        .map((row) => AbsensiGuru.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<List<BankSoalGuru>> bankSoal() async {
    final rows = await muatSemuaHalaman(_api, '/api/bank-soal');

    return rows.map(BankSoalGuru.fromJson).toList(growable: false);
  }

  @override
  Future<BankSoalGuru> buatBankSoal({
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.postJson(
      '/api/bank-soal',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'judul': judul,
        'deskripsi': deskripsi,
      },
    );
    final bankSoal = BankSoalGuru.fromJson(body);

    if (berkas == null) {
      return bankSoal;
    }

    final uploaded = await _api.postMultipart(
      '/api/bank-soal/${bankSoal.id}/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return BankSoalGuru.fromJson(uploaded);
  }

  @override
  Future<BankSoalGuru> ubahBankSoal({
    required int bankSoalId,
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.patchJson(
      '/api/bank-soal/$bankSoalId',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'judul': judul,
        'deskripsi': deskripsi,
      },
    );
    final bankSoal = BankSoalGuru.fromJson(body);

    if (berkas == null) {
      return bankSoal;
    }

    final uploaded = await _api.postMultipart(
      '/api/bank-soal/$bankSoalId/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return BankSoalGuru.fromJson(uploaded);
  }

  @override
  Future<void> hapusBankSoal(int bankSoalId) {
    return _api.delete('/api/bank-soal/$bankSoalId');
  }

  static String _tanggalApi(DateTime value) {
    String dua(int angka) => angka.toString().padLeft(2, '0');

    return '${value.year}-${dua(value.month)}-${dua(value.day)}';
  }

  @override
  Future<List<MateriGuru>> materi() async {
    final rows = await muatSemuaHalaman(_api, '/api/materi');

    return rows.map(MateriGuru.fromJson).toList(growable: false);
  }

  @override
  Future<MateriGuru> buatMateri({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.postJson(
      '/api/materi',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'kelas_id': kelasId,
        'judul': judul,
        if (deskripsi != null && deskripsi.trim().isNotEmpty)
          'deskripsi': deskripsi.trim(),
      },
    );
    final materi = MateriGuru.fromJson(body);

    if (berkas == null) {
      return materi;
    }

    return _unggahMateri(materi.id, berkas);
  }

  @override
  Future<MateriGuru> ubahMateri({
    required int materiId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.patchJson(
      '/api/materi/$materiId',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'kelas_id': kelasId,
        'judul': judul,
        'deskripsi': deskripsi != null && deskripsi.trim().isNotEmpty
            ? deskripsi.trim()
            : null,
      },
    );
    final materi = MateriGuru.fromJson(body);

    if (berkas == null) {
      return materi;
    }

    return _unggahMateri(materiId, berkas);
  }

  Future<MateriGuru> _unggahMateri(int materiId, BerkasTerpilih berkas) async {
    final body = await _api.postMultipart(
      '/api/materi/$materiId/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return MateriGuru.fromJson(body);
  }

  @override
  Future<void> hapusMateri(int materiId) {
    return _api.delete('/api/materi/$materiId');
  }

  @override
  Future<List<TugasGuru>> tugas() async {
    final rows = await muatSemuaHalaman(_api, '/api/tugas');

    return rows.map(TugasGuru.fromJson).toList(growable: false);
  }

  @override
  Future<TugasGuru> detailTugas(int tugasId) async {
    final body = await _api.getJson('/api/tugas/$tugasId');

    return TugasGuru.fromJson(body);
  }

  @override
  Future<TugasGuru> buatTugas({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.postJson(
      '/api/tugas',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'kelas_id': kelasId,
        'judul': judul,
        'deadline': deadline.toUtc().toIso8601String(),
        if (deskripsi != null && deskripsi.trim().isNotEmpty)
          'deskripsi': deskripsi.trim(),
      },
    );
    final tugas = TugasGuru.fromJson(body);

    if (berkas == null) {
      return tugas;
    }

    final uploaded = await _api.postMultipart(
      '/api/tugas/${tugas.id}/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return TugasGuru.fromJson(uploaded);
  }

  @override
  Future<TugasGuru> ubahTugas({
    required int tugasId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    BerkasTerpilih? berkas,
  }) async {
    final body = await _api.patchJson(
      '/api/tugas/$tugasId',
      data: {
        'guru_id': guruId,
        'mata_pelajaran_id': mataPelajaranId,
        'kelas_id': kelasId,
        'judul': judul,
        'deadline': deadline.toUtc().toIso8601String(),
        'deskripsi': deskripsi != null && deskripsi.trim().isNotEmpty
            ? deskripsi.trim()
            : null,
      },
    );
    final tugas = TugasGuru.fromJson(body);

    if (berkas == null) {
      return tugas;
    }

    final uploaded = await _api.postMultipart(
      '/api/tugas/$tugasId/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return TugasGuru.fromJson(uploaded);
  }

  @override
  Future<void> hapusTugas(int tugasId) {
    return _api.delete('/api/tugas/$tugasId');
  }

  @override
  Future<List<PengumpulanGuru>> pengumpulan({int? tugasId}) async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/pengumpulan-tugas',
      query: {if (tugasId != null) 'tugas_id': tugasId},
    );

    return rows.map(PengumpulanGuru.fromJson).toList(growable: false);
  }

  @override
  Future<PengumpulanGuru> nilaiTugas({
    required int pengumpulanId,
    required double nilai,
    String? catatan,
  }) async {
    final body = await _api.patchJson(
      '/api/pengumpulan-tugas/$pengumpulanId/nilai',
      data: {
        'nilai': nilai,
        'catatan_guru': catatan?.trim(),
      },
    );

    return PengumpulanGuru.fromJson(body);
  }

  @override
  Future<List<NilaiGuru>> nilaiSemester() async {
    final rows = await muatSemuaHalaman(_api, '/api/nilai-semester');

    return rows.map(NilaiGuru.fromJson).toList(growable: false);
  }

  @override
  Future<NilaiGuru> simpanNilai({
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  }) async {
    final body = await _api.postJson(
      '/api/nilai-semester',
      data: {
        'siswa_id': siswaId,
        'mata_pelajaran_id': mataPelajaranId,
        'guru_id': guruId,
        'kelas_id': kelasId,
        'tahun_ajaran_id': tahunAjaranId,
        'semester': semester,
        'nilai': nilai,
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan_guru': catatan.trim(),
        'status_lulus': statusLulus,
      },
    );

    return NilaiGuru.fromJson(body);
  }

  @override
  Future<NilaiGuru> ubahNilai({
    required int nilaiId,
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  }) async {
    final body = await _api.patchJson(
      '/api/nilai-semester/$nilaiId',
      data: {
        'siswa_id': siswaId,
        'mata_pelajaran_id': mataPelajaranId,
        'guru_id': guruId,
        'kelas_id': kelasId,
        'tahun_ajaran_id': tahunAjaranId,
        'semester': semester,
        'nilai': nilai,
        'catatan_guru': catatan?.trim(),
        'status_lulus': statusLulus,
      },
    );

    return NilaiGuru.fromJson(body);
  }

  @override
  Future<List<TahunAjaranGuru>> tahunAjaran() async {
    final rows = await _api.getList('/api/tahun-ajaran');

    return rows
        .whereType<Map>()
        .map((row) => TahunAjaranGuru.fromJson(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }
}
