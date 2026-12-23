import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/core/utils/device_support.dart';

void main() {
  test('menolak web walau platform terdeteksi Android', () {
    expect(
      perangkatDidukung(
        isWeb: true,
        platform: TargetPlatform.android,
        isPhysicalDevice: true,
        sdkInt: 34,
      ),
      isFalse,
    );
  });

  test('menolak platform desktop dan iOS', () {
    for (final platform in [
      TargetPlatform.iOS,
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      expect(
        perangkatDidukung(
          isWeb: false,
          platform: platform,
          isPhysicalDevice: true,
          sdkInt: 34,
        ),
        isFalse,
        reason: 'Platform $platform seharusnya ditolak',
      );
    }
  });

  test('menolak emulator Android', () {
    expect(
      perangkatDidukung(
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: false,
        sdkInt: 34,
      ),
      isFalse,
    );
  });

  test('menolak Android di bawah API 33', () {
    for (final sdkInt in [23, 29, 31, 32]) {
      expect(
        perangkatDidukung(
          isWeb: false,
          platform: TargetPlatform.android,
          isPhysicalDevice: true,
          sdkInt: sdkInt,
        ),
        isFalse,
        reason: 'API $sdkInt seharusnya ditolak',
      );
    }
  });

  test('menerima HP Android fisik API 33 (Android 13)', () {
    expect(
      perangkatDidukung(
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: true,
        sdkInt: androidMinSdk,
      ),
      isTrue,
    );
    expect(androidMinSdk, 33);
  });

  test('menerima HP Android fisik API 34 ke atas', () {
    for (final sdkInt in [34, 35, 36]) {
      expect(
        perangkatDidukung(
          isWeb: false,
          platform: TargetPlatform.android,
          isPhysicalDevice: true,
          sdkInt: sdkInt,
        ),
        isTrue,
        reason: 'API $sdkInt seharusnya diterima',
      );
    }
  });
}
