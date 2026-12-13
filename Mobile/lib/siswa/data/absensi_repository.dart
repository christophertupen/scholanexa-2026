import '../../shared/absensi/absensi_item.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_pagination.dart';

abstract interface class AbsensiSiswaRepository {
  /// Seluruh catatan absensi milik siswa yang sedang login.
  Future<List<AbsensiItem>> riwayat();
}

class ApiAbsensiSiswaRepository implements AbsensiSiswaRepository {
  ApiAbsensiSiswaRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<AbsensiItem>> riwayat() async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/absensi',
      batasHalaman: 100,
    );

    return rows.map(AbsensiItem.fromJson).toList(growable: false);
  }
}
