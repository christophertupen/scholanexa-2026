import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/siswa/belajar/bank_soal_page.dart';
import 'package:projek/siswa/state/belajar_providers.dart';
import 'package:projek/core/network/api_exception.dart';
import 'package:projek/core/theme/app_theme.dart';

import '../helpers/fake_belajar.dart';

Future<void> _pump(WidgetTester tester, FakeBelajarRepository repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        belajarRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [
          Locale('id', 'ID'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const BankSoalSiswaPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('BankSoalSiswaPage', () {
    testWidgets('menampilkan daftar bank soal beserta tombol unduh',
        (tester) async {
      final repo = FakeBelajarRepository(
        bankSoalItems: [
          bankSoalItem(),
          bankSoalItem(
            id: 2,
            judul: 'Paket Soal SNBT Literasi',
            mataPelajaran: 'Bahasa Indonesia',
          ),
        ],
      );

      await _pump(tester, repo);

      expect(find.text('Paket Soal SNBT Penalaran Umum'), findsOneWidget);
      expect(find.text('Paket Soal SNBT Literasi'), findsOneWidget);
      expect(find.text('Unduh PDF'), findsNWidgets(2));
      expect(repo.bankSoalCalls, 1);
    });

    testWidgets('menampilkan keadaan kosong', (tester) async {
      await _pump(tester, FakeBelajarRepository());

      expect(find.text('Belum ada bank soal'), findsOneWidget);
    });

    testWidgets('akses ditolak untuk siswa yang bukan kelas 12',
        (tester) async {
      final repo = FakeBelajarRepository()
        ..bankSoalError = const ApiException(
          message: 'Anda tidak memiliki akses ke data ini.',
          statusCode: 403,
        );

      await _pump(tester, repo);

      expect(find.text('Khusus siswa kelas 12'), findsOneWidget);
      expect(find.text('Unduh PDF'), findsNothing);
    });
  });
}
