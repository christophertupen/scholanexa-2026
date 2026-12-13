import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';
import 'package:projek/siswa/models/tugas_item.dart';
import 'package:projek/siswa/nilai/nilai_page.dart';
import 'package:projek/siswa/state/belajar_providers.dart';
import 'package:projek/siswa/state/ringkasan_providers.dart';
import 'package:projek/core/theme/app_theme.dart';

import '../helpers/fake_belajar.dart';
import '../helpers/fake_ringkasan.dart';

Future<void> _pumpNilaiPage(
  WidgetTester tester, {
  required FakeNilaiRepository nilaiRepo,
  required FakeBelajarRepository belajarRepo,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nilaiRepositoryProvider.overrideWithValue(nilaiRepo),
        belajarRepositoryProvider.overrideWithValue(belajarRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [
          Locale('id', 'ID'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Scaffold(body: NilaiSiswaPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('NilaiSiswaPage', () {
    testWidgets('menampilkan nilai semester, catatan guru, tugas, dan riwayat',
        (tester) async {
      final nilaiRepo = FakeNilaiRepository(
        items: const [
          NilaiSemesterItem(
            id: 1,
            semester: 'Ganjil',
            tahunAjaran: '2026/2027',
            mataPelajaran: 'Matematika',
            guru: 'Bu Sari Wulandari',
            nilai: 88,
            statusLulus: 'lulus',
            catatanGuru: 'Aktif di kelas dan cepat memahami materi.',
          ),
          NilaiSemesterItem(
            id: 2,
            semester: 'Genap',
            tahunAjaran: '2025/2026',
            mataPelajaran: 'Fisika',
            guru: 'Pak Hendra',
            nilai: 84,
            statusLulus: 'lulus',
          ),
        ],
      );

      final belajarRepo = FakeBelajarRepository(
        tugasItems: [
          TugasItem(
            id: 10,
            judul: 'Latihan Soal Limit',
            mataPelajaran: 'Matematika',
            guru: 'Bu Sari Wulandari',
            pengumpulan: PengumpulanItem(
              id: 100,
              tugasId: 10,
              status: 'dinilai',
              nilai: 92,
              dinilaiAt: DateTime(2026, 10, 20),
            ),
          ),
          const TugasItem(
            id: 11,
            judul: 'Tugas Belum Dinilai',
            mataPelajaran: 'Fisika',
            guru: 'Pak Hendra',
          ),
        ],
      );

      await _pumpNilaiPage(
        tester,
        nilaiRepo: nilaiRepo,
        belajarRepo: belajarRepo,
      );

      // Sub-tab Semester (default).
      expect(find.text('Matematika'), findsOneWidget);
      expect(find.text('88'), findsOneWidget);
      expect(find.text('Catatan Guru'), findsOneWidget);
      expect(
        find.text('Aktif di kelas dan cepat memahami materi.'),
        findsOneWidget,
      );

      // Pindah ke sub-tab Tugas.
      await tester.tap(find.byKey(const Key('nilai-tab-tugas')));
      await tester.pumpAndSettle();

      expect(find.text('Latihan Soal Limit'), findsOneWidget);
      expect(find.text('92'), findsOneWidget);
      expect(find.text('Tugas Belum Dinilai'), findsNothing);

      // Pindah ke sub-tab Riwayat.
      await tester.tap(find.byKey(const Key('nilai-tab-riwayat')));
      await tester.pumpAndSettle();

      expect(find.text('Perkembangan Rata-rata Nilai'), findsOneWidget);
      expect(find.text('REKAP TIAP SEMESTER'), findsOneWidget);
      expect(find.text('Ganjil 2026/2027'), findsOneWidget);
      expect(find.text('Genap 2025/2026'), findsOneWidget);
    });

    testWidgets('menampilkan empty state saat data nilai kosong',
        (tester) async {
      await _pumpNilaiPage(
        tester,
        nilaiRepo: FakeNilaiRepository(),
        belajarRepo: FakeBelajarRepository(),
      );

      expect(find.text('Belum ada nilai semester'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nilai-tab-tugas')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada nilai tugas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nilai-tab-riwayat')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada riwayat nilai'), findsOneWidget);
    });
  });
}
