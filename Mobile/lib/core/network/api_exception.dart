import 'package:dio/dio.dart';

/// Error terpadu untuk seluruh panggilan API.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  String? fieldError(String field) {
    final messages = fieldErrors[field];

    if (messages == null || messages.isEmpty) {
      return null;
    }

    return messages.first;
  }

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;
    var message = _fallbackMessage(error);
    final fieldErrors = <String, List<String>>{};

    if (data is Map) {
      final rawMessage = data['message'];

      if (rawMessage is String && rawMessage.trim().isNotEmpty) {
        message = rawMessage;
      }

      final rawErrors = data['errors'];

      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          final messages = <String>[];

          if (value is List) {
            for (final item in value) {
              if (item != null) {
                messages.add(item.toString());
              }
            }
          } else if (value != null) {
            messages.add(value.toString());
          }

          if (messages.isNotEmpty) {
            fieldErrors[key.toString()] = messages;
          }
        });
      }
    }

    return ApiException(
      message: message,
      statusCode: response?.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  static String _fallbackMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'Koneksi ke server terlalu lama. Periksa jaringan Anda.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa jaringan Anda.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat server tidak valid.';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode;

        if (code == 401) {
          return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
        }

        if (code == 403) {
          return 'Anda tidak memiliki akses ke data ini.';
        }

        if (code == 404) {
          return 'Data tidak ditemukan.';
        }

        if (code == 429) {
          return 'Terlalu banyak permintaan. Coba lagi sebentar.';
        }

        if (code != null && code >= 500) {
          return 'Server sedang bermasalah. Coba lagi nanti.';
        }

        return 'Terjadi kesalahan. Silakan coba lagi.';
      case DioExceptionType.unknown:
        return 'Terjadi kesalahan tak terduga.';
    }
  }

  @override
  String toString() => 'ApiException(${statusCode ?? '-'}): $message';
}
