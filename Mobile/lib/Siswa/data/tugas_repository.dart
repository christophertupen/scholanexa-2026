import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/tugas_ringkasan.dart';

abstract interface class TugasRepository {
  /// Ringkasan tugas kelas dan pengumpulan milik siswa.
  Future<TugasRingkasan> ringkasan();
}

/// Membaca dua endpoint REST yang sudah tersedia untuk siswa:
/// `/api/tugas` (tugas kelas) dan `/api/pengumpulan-tugas` (jawaban siswa).
class ApiTugasRepository implements TugasRepository {
  ApiTugasRepository(this._api);

  final ApiClient _api;

  @override
  Future<TugasRingkasan> ringkasan() async {
    final hasil = await Future.wait([
      _api.getJson('/api/tugas'),
      _api.getJson('/api/pengumpulan-tugas'),
    ]);

    return TugasRingkasan(
      total: _total(hasil[0], 'tugas'),
      terkumpul: _total(hasil[1], 'pengumpulan tugas'),
    );
  }

  /// Respons paginasi backend menaruh jumlah baris pada `total`.
  int _total(Map<String, dynamic> body, String label) {
    final total = body['total'];

    if (total is num) {
      return total.toInt();
    }

    final data = body['data'];

    if (data is List) {
      return data.length;
    }

    throw ApiException(message: 'Data $label tidak dikenali.');
  }
}
