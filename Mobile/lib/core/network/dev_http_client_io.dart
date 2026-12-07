import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../config/app_config.dart';

/// Mengizinkan sertifikat self-signed milik nginx lokal saat mode debug.
///
/// Hanya dipakai untuk host pengembangan (`localhost`, `127.0.0.1`,
/// `10.0.2.2`). Build release tidak pernah memakai override ini.
void applyDevCertificateOverride(Dio dio) {
  if (!AppConfig.allowInsecureLocalhost) {
    return;
  }

  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();

      client.badCertificateCallback = (_, __, ___) => true;

      return client;
    },
  );
}
