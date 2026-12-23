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

  /// IP LAN laptop yang menjalankan backend (WSL) untuk HP fisik Android.
  ///
  /// Windows meneruskan port `8443` ke nginx WSL port `443` lewat port proxy.
  /// Ganti lewat `--dart-define=API_BASE_URL=...` bila IP LAN berubah.
  static const String lanHost = '192.168.1.3';
  static const int lanPort = 8443;

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Android memakai IP LAN agar hanya HP fisik yang bisa terhubung;
  /// platform lain memakai `localhost` (namun diblokir di `main.dart`).
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'https://localhost';
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'https://$lanHost:$lanPort',
      _ => 'https://localhost',
    };
  }

  static String get apiBaseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : defaultBaseUrl;

  /// Hanya aktif di debug dan hanya untuk host pengembangan
  /// (`localhost`, `127.0.0.1`, `10.0.2.2`, dan IP LAN laptop).
  static bool get allowInsecureLocalhost {
    if (!kDebugMode) {
      return false;
    }

    final host = Uri.tryParse(apiBaseUrl)?.host ?? '';

    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host == lanHost;
  }
}
