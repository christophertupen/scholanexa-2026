import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/core/theme/app_theme.dart';
import 'package:projek/core/widgets/unsupported_device_page.dart';

void main() {
  testWidgets('halaman perangkat tidak didukung menjelaskan syarat Android 13+',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const UnsupportedDevicePage(),
      ),
    );

    expect(find.text('Perangkat Tidak Didukung'), findsOneWidget);
    expect(find.textContaining('Android 13'), findsOneWidget);
    expect(find.textContaining('emulator'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
