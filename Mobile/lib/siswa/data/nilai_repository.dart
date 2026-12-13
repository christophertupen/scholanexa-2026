import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../shared/models/nilai_semester_item.dart';

abstract interface class NilaiRepository {
  /// Seluruh nilai semester milik siswa yang sedang login.
  Future<List<NilaiSemesterItem>> daftar();
}

/// Mengambil nilai lewat `GET /api/nilai-semester`; backend otomatis membatasi
/// data ke siswa pemilik token.
class ApiNilaiRepository implements NilaiRepository {
  ApiNilaiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<NilaiSemesterItem>> daftar() async {
    final body = await _api.getJson('/api/nilai-semester');
    final rows = body['data'];

    if (rows is! List) {
      throw const ApiException(message: 'Data nilai tidak dikenali.');
    }

    return rows
        .whereType<Map>()
        .map((row) => NilaiSemesterItem.fromJson(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }
}
