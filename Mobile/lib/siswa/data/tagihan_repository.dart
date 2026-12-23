import '../../core/network/api_client.dart';
import '../../core/network/api_pagination.dart';
import '../../shared/models/tagihan_item.dart';

abstract interface class TagihanSiswaRepository {
  /// Seluruh tagihan milik siswa yang sedang login; backend memfilter
  /// berdasarkan token sehingga siswa tidak dapat melihat tagihan lain.
  Future<List<TagihanItem>> tagihan();
}

class ApiTagihanSiswaRepository implements TagihanSiswaRepository {
  ApiTagihanSiswaRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<TagihanItem>> tagihan() async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/tagihan',
      batasHalaman: 100,
    );

    return rows.map(TagihanItem.fromJson).toList(growable: false);
  }
}
