import 'package:flutter/foundation.dart';

/// Konfigurasi aplikasi yang bisa dioverride saat menjalankan aplikasi:
///
/// ```bash
/// flutter run --dart-define=API_BASE_URL=https://10.0.2.2
/// ```
abstract final class AppConfig {
  static const String appName = 'ScholaNexa';
  static const String appVersion = '1.0.0';
  static const String deviceName = 'ScholaNexa Mobile';

  /// Nama sekolah untuk tampilan sampai profil sekolah tersedia dari backend.
  static const String schoolName = String.fromEnvironment(
    'SCHOOL_NAME',
    defaultValue: 'SMA Negeri 1',
  );

  /// Web / Server OAuth Client ID untuk verifikasi token Google di backend.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Android emulator memakai `10.0.2.2`; platform lain memakai `localhost`.
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'https://localhost';
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'https://10.0.2.2',
      _ => 'https://localhost',
    };
  }

  static String get apiBaseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : defaultBaseUrl;

  /// Hanya aktif di debug dan hanya untuk host lokal (sertifikat dev
  /// nginx bersifat self-signed).
  static bool get allowInsecureLocalhost {
    if (!kDebugMode) {
      return false;
    }

    final host = Uri.tryParse(apiBaseUrl)?.host ?? '';

    return host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
  }
}
