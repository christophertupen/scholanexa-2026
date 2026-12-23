import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/device_support.dart';
import 'core/widgets/unsupported_device_page.dart';

/// Aplikasi hanya boleh berjalan di HP Android fisik dengan Android 13+.
///
/// Desktop, web, emulator, dan perangkat Android di bawah API 33 diblokir
/// agar alur uji selalu memakai perangkat sungguhan.
Future<bool> _perangkatDidukung() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }

  try {
    final info = await DeviceInfoPlugin().androidInfo;

    return perangkatDidukung(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
      isPhysicalDevice: info.isPhysicalDevice,
      sdkInt: info.version.sdkInt,
    );
  } catch (_) {
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!await _perangkatDidukung()) {
    runApp(
      MaterialApp(
        title: 'ScholaNexa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const UnsupportedDevicePage(),
      ),
    );

    return;
  }

  Intl.defaultLocale = 'id_ID';
  await initializeDateFormatting('id_ID');

  runApp(const ProviderScope(child: ScholaNexaApp()));
}
