import 'package:flutter/foundation.dart';

/// Versi Android minimum yang didukung: Android 13 (API Level 33).
const int androidMinSdk = 33;

/// Apakah platform dan perangkat boleh menjalankan aplikasi.
///
/// Aplikasi hanya untuk HP Android fisik dengan Android 13 ke atas. Web,
/// desktop, emulator, dan Android di bawah API 33 ditolak.
bool perangkatDidukung({
  required bool isWeb,
  required TargetPlatform platform,
  required bool isPhysicalDevice,
  required int sdkInt,
}) {
  if (isWeb || platform != TargetPlatform.android) {
    return false;
  }

  return isPhysicalDevice && sdkInt >= androidMinSdk;
}
