import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'dev_http_client_io.dart'
    if (dart.library.html) 'dev_http_client_stub.dart';

typedef UnauthorizedHandler = Future<void> Function();

/// Klien HTTP tunggal untuk seluruh aplikasi.
///
/// - Menambahkan `Authorization: Bearer <token>` dari [TokenStore].
/// - Memetakan error Dio menjadi [ApiException] berbahasa Indonesia.
/// - Memanggil [UnauthorizedHandler] saat token ditolak (selain endpoint auth
///   publik seperti login/register/OTP).
class ApiClient {
  ApiClient({
    required TokenStore tokenStorage,
    UnauthorizedHandler? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _onUnauthorized = onUnauthorized {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        responseType: ResponseType.json,
        headers: const {
          'Accept': 'application/json',
          'X-Device-Name': AppConfig.deviceName,
        },
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );

    applyDevCertificateOverride(_dio);

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              _shouldNotifyUnauthorized(error.requestOptions.path)) {
            await _onUnauthorized?.call();
          }

          handler.next(error);
        },
      ),
    );
  }

  late final Dio _dio;

  final TokenStore _tokenStorage;
  UnauthorizedHandler? _onUnauthorized;

  /// Dipasang oleh provider setelah controller dibuat untuk menghindari
  /// dependensi melingkar.
  set onUnauthorized(UnauthorizedHandler? handler) {
    _onUnauthorized = handler;
  }

  String get baseUrl => _dio.options.baseUrl;

  static const Set<String> _publicAuthSuffixes = {
    '/auth/login',
    '/auth/register',
    '/auth/verify-otp',
    '/auth/resend-otp',
  };

  static bool _shouldNotifyUnauthorized(String path) {
    final cleanPath = path.split('?').first;

    return !_publicAuthSuffixes.any(cleanPath.endsWith);
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data =
        await _run(() => _dio.get<dynamic>(path, queryParameters: query));

    return _asMap(data);
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data =
        await _run(() => _dio.get<dynamic>(path, queryParameters: query));

    if (data is List) {
      return data;
    }

    throw const ApiException(message: 'Respons server tidak dikenali.');
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? data,
  }) async {
    final body = await _run(() => _dio.post<dynamic>(path, data: data));

    return _asMap(body);
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Object? data,
  }) async {
    final body = await _run(() => _dio.put<dynamic>(path, data: data));

    return _asMap(body);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Object? data,
  }) async {
    final body = await _run(() => _dio.patch<dynamic>(path, data: data));

    return _asMap(body);
  }

  Future<void> delete(String path) async {
    await _run(() => _dio.delete<dynamic>(path));
  }

  /// Unggah berkas (materi, jawaban tugas, bukti pembayaran).
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required FormData data,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final body = await _run(
      () => _dio.post<dynamic>(
        path,
        data: data,
        onSendProgress: onSendProgress,
      ),
    );

    return _asMap(body);
  }

  Future<dynamic> _run(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();

      return response.data;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  static Map<String, dynamic> _asMap(dynamic body) {
    if (body is Map) {
      return Map<String, dynamic>.from(body);
    }

    throw const ApiException(message: 'Respons server tidak dikenali.');
  }
}
