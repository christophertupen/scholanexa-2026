import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/core/network/api_exception.dart';

DioException _badResponse(int statusCode, dynamic data) {
  final options = RequestOptions(path: '/api/contoh');

  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: data,
    ),
  );
}

void main() {
  group('ApiException.fromDio', () {
    test('membaca message dan errors dari backend', () {
      final error = ApiException.fromDio(
        _badResponse(422, {
          'message': 'The given data was invalid.',
          'errors': {
            'email': ['Format email tidak valid.'],
            'password': ['Password minimal 8 karakter.'],
          },
        }),
      );

      expect(error.statusCode, 422);
      expect(error.message, 'The given data was invalid.');
      expect(error.fieldError('email'), 'Format email tidak valid.');
      expect(error.fieldError('password'), 'Password minimal 8 karakter.');
      expect(error.fieldError('nis'), isNull);
    });

    test('memakai pesan Indonesia untuk 401 tanpa body', () {
      final error = ApiException.fromDio(_badResponse(401, null));

      expect(error.isUnauthorized, isTrue);
      expect(
        error.message,
        'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    });

    test('memakai pesan Indonesia untuk 403 dan 429', () {
      expect(
        ApiException.fromDio(_badResponse(403, null)).message,
        'Anda tidak memiliki akses ke data ini.',
      );
      expect(
        ApiException.fromDio(_badResponse(429, null)).message,
        'Terlalu banyak permintaan. Coba lagi sebentar.',
      );
    });

    test('menangani kegagalan koneksi', () {
      final error = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/api/contoh'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(error.statusCode, isNull);
      expect(
        error.message,
        'Tidak dapat terhubung ke server. Periksa jaringan Anda.',
      );
    });
  });
}
