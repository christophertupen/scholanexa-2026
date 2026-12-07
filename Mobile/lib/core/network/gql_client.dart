import 'api_client.dart';
import 'api_exception.dart';

/// Klien GraphQL tipis di atas [ApiClient] agar Bearer token, timeout, dan
/// pemetaan error tetap memakai satu jalur HTTP.
class GqlClient {
  GqlClient(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> query(
    String document, {
    Map<String, dynamic>? variables,
  }) async {
    final body = await _api.postJson(
      '/api/graphql',
      data: {
        'query': document,
        if (variables != null) 'variables': variables,
      },
    );

    final errors = body['errors'];

    if (errors is List && errors.isNotEmpty) {
      // Pesan resolver berbahasa Inggris/teknis; tampilkan versi ramah pengguna.
      throw const ApiException(
        message: 'Data tidak dapat dimuat. Silakan coba lagi.',
      );
    }

    final data = body['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw const ApiException(message: 'Respons server tidak dikenali.');
  }
}
