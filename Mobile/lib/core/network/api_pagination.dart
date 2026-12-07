import 'api_client.dart';
import 'api_exception.dart';

/// Mengambil seluruh baris dari endpoint paginasi Laravel/FastAPI.
///
/// Backend memakai `per_page` tetap (20) dan mengirim `last_page`, sehingga
/// aplikasi perlu meminta halaman berikutnya agar data tidak terpotong.
Future<List<Map<String, dynamic>>> muatSemuaHalaman(
  ApiClient api,
  String path, {
  Map<String, dynamic>? query,
  int batasHalaman = 20,
}) async {
  final rows = <Map<String, dynamic>>[];
  var halaman = 1;

  while (true) {
    final body = await api.getJson(
      path,
      query: {
        ...?query,
        'page': halaman,
      },
    );
    final data = body['data'];

    if (data is! List) {
      throw const ApiException(message: 'Data dari server tidak dikenali.');
    }

    rows.addAll(
      data.whereType<Map>().map((row) => Map<String, dynamic>.from(row)),
    );

    final lastPage = body['last_page'];
    final totalHalaman = lastPage is num ? lastPage.toInt() : 1;

    if (halaman >= totalHalaman || halaman >= batasHalaman) {
      break;
    }

    halaman++;
  }

  return rows;
}
