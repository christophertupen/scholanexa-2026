import 'package:dio/dio.dart';

import '../../core/files/berkas_picker.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/api_pagination.dart';
import '../models/materi_item.dart';
import '../models/bank_soal_item.dart';
import '../models/tugas_item.dart';

abstract interface class BelajarRepository {
  /// Seluruh materi kelas siswa.
  Future<List<MateriItem>> materi();

  /// Bank soal untuk persiapan SNBT (hanya siswa kelas 12).
  Future<List<BankSoalItem>> bankSoal();

  /// Seluruh tugas kelas siswa beserta pengumpulannya.
  Future<List<TugasItem>> tugas();

  /// Membuat pengumpulan baru lalu mengunggah berkas jawaban.
  Future<PengumpulanItem> kumpulkan({
    required int tugasId,
    required int siswaId,
    required BerkasTerpilih berkas,
  });

  /// Mengganti berkas jawaban pada pengumpulan yang sudah ada.
  Future<PengumpulanItem> gantiBerkas({
    required int pengumpulanId,
    required BerkasTerpilih berkas,
  });
}

/// Membaca materi/tugas lewat REST dan mengunggah jawaban ke
/// `/api/pengumpulan-tugas`.
class ApiBelajarRepository implements BelajarRepository {
  ApiBelajarRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<MateriItem>> materi() async {
    final rows = await muatSemuaHalaman(_api, '/api/materi');

    return rows.map(MateriItem.fromJson).toList(growable: false);
  }

  @override
  Future<List<BankSoalItem>> bankSoal() async {
    final rows = await muatSemuaHalaman(_api, '/api/bank-soal');

    return rows.map(BankSoalItem.fromJson).toList(growable: false);
  }

  @override
  Future<List<TugasItem>> tugas() async {
    final hasil = await Future.wait([
      muatSemuaHalaman(_api, '/api/tugas'),
      muatSemuaHalaman(_api, '/api/pengumpulan-tugas'),
    ]);
    final pengumpulan = <int, PengumpulanItem>{};

    for (final row in hasil[1]) {
      final item = PengumpulanItem.fromJson(row);
      pengumpulan[item.tugasId] = item;
    }

    return hasil[0].map((row) {
      final tugas = TugasItem.fromJson(row);

      return tugas.denganPengumpulan(pengumpulan[tugas.id]);
    }).toList(growable: false);
  }

  @override
  Future<PengumpulanItem> kumpulkan({
    required int tugasId,
    required int siswaId,
    required BerkasTerpilih berkas,
  }) async {
    final sekarang = DateTime.now().toUtc().toIso8601String();

    // Berkas jawaban diisi oleh endpoint unggah setelah baris pengumpulan dibuat.
    await _api.postJson(
      '/api/pengumpulan-tugas',
      data: {
        'tugas_id': tugasId,
        'siswa_id': siswaId,
        'file_name': berkas.nama,
        'waktu_kumpul': sekarang,
        'status': 'dikumpulkan',
      },
    );

    final rows = await muatSemuaHalaman(
      _api,
      '/api/pengumpulan-tugas',
      query: {'tugas_id': tugasId},
    );

    for (final row in rows) {
      final item = PengumpulanItem.fromJson(row);

      if (item.tugasId == tugasId) {
        return _unggah(item.id, berkas);
      }
    }

    throw const ApiException(
      message: 'Pengumpulan tugas tidak ditemukan setelah disimpan.',
    );
  }

  @override
  Future<PengumpulanItem> gantiBerkas({
    required int pengumpulanId,
    required BerkasTerpilih berkas,
  }) {
    return _unggah(pengumpulanId, berkas);
  }

  Future<PengumpulanItem> _unggah(
    int pengumpulanId,
    BerkasTerpilih berkas,
  ) async {
    final body = await _api.postMultipart(
      '/api/pengumpulan-tugas/$pengumpulanId/upload',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          berkas.bytes,
          filename: berkas.nama,
        ),
      }),
    );

    return PengumpulanItem.fromJson(body);
  }
}
