import '../../core/network/api_exception.dart';
import '../../core/network/gql_client.dart';
import '../../shared/models/jadwal_item.dart';

abstract interface class JadwalRepository {
  /// Jadwal untuk satu hari (`senin` ... `minggu`).
  Future<List<JadwalItem>> untukHari(String hari);
}

/// Mengambil jadwal lewat query GraphQL yang otomatis dibatasi role oleh
/// backend: siswa hanya kelasnya sendiri.
class ApiJadwalRepository implements JadwalRepository {
  ApiJadwalRepository(this._gql);

  final GqlClient _gql;

  static const String _query = r'''
query JadwalHari($hari: String) {
  jadwal(hari: $hari) {
    id
    hari
    jamMulai
    jamSelesai
    ruang
    mataPelajaran { namaMapel }
    guru { nama }
  }
}
''';

  @override
  Future<List<JadwalItem>> untukHari(String hari) async {
    final data = await _gql.query(
      _query,
      variables: {'hari': hari},
    );
    final rows = data['jadwal'];

    if (rows is! List) {
      throw const ApiException(message: 'Data jadwal tidak dikenali.');
    }

    return rows
        .whereType<Map>()
        .map((row) => JadwalItem.fromGraphql(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }
}
