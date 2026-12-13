import '../network/api_client.dart';

/// Kontrak pengambil berkas mentah agar pratinjau PDF mudah diuji.
abstract interface class PengambilBerkas {
  Future<BerkasUnduhan> ambil(String path);
}

/// Implementasi nyata: unduh byte berkas dari API tanpa membukanya.
class ApiPengambilBerkas implements PengambilBerkas {
  ApiPengambilBerkas(this._api);

  final ApiClient _api;

  @override
  Future<BerkasUnduhan> ambil(String path) => _api.downloadFile(path);
}
