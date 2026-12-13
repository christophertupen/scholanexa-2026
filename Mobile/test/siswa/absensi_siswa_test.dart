import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/siswa/absensi/absensi_page.dart';
import 'package:projek/siswa/data/absensi_repository.dart';
import 'package:projek/siswa/state/absensi_providers.dart';
import 'package:projek/shared/absensi/absensi_item.dart';

class _FakeAbsensiSiswaRepository implements AbsensiSiswaRepository {
  _FakeAbsensiSiswaRepository(this.rows);

  final List<AbsensiItem> rows;
  int calls = 0;

  @override
  Future<List<AbsensiItem>> riwayat() async {
    calls++;

    return rows;
  }
}

AbsensiItem _row({
  required int id,
  required StatusKehadiran status,
  required DateTime tanggal,
  required String mapel,
  String? keterangan,
}) {
  return AbsensiItem(
    id: id,
    jadwalId: id,
    siswaId: 10,
    status: status,
    tanggal: tanggal,
    mataPelajaran: mapel,
    jamMulai: '07:00',
    jamSelesai: '08:30',
    keterangan: keterangan,
  );
}

Widget _app(AbsensiSiswaRepository repository) {
  return ProviderScope(
    overrides: [
      absensiSiswaRepositoryProvider.overrideWithValue(repository),
    ],
    child: const MaterialApp(home: AbsensiSiswaPage()),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan rekap, rincian mapel, dan filter bulan',
      (tester) async {
    final repository = _FakeAbsensiSiswaRepository([
      _row(
        id: 1,
        status: StatusKehadiran.hadir,
        tanggal: DateTime(2026, 12, 1),
        mapel: 'Matematika',
      ),
      _row(
        id: 2,
        status: StatusKehadiran.sakit,
        tanggal: DateTime(2026, 12, 2),
        mapel: 'Matematika',
        keterangan: 'Demam.',
      ),
      _row(
        id: 3,
        status: StatusKehadiran.alpa,
        tanggal: DateTime(2026, 11, 10),
        mapel: 'Fisika',
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('3 catatan kehadiran'), findsOneWidget);
    expect(find.text('Hadir 33%'), findsOneWidget);
    expect(find.text('Rekap per mata pelajaran'), findsOneWidget);
    expect(find.text('Matematika'), findsWidgets);
    expect(find.text('Fisika'), findsWidgets);
    expect(find.byKey(const ValueKey('siswa-ringkasan-hadir')), findsOneWidget);
    expect(find.byKey(const ValueKey('siswa-ringkasan-alpa')), findsOneWidget);

    await tester.tap(find.text('November 2026'));
    await tester.pumpAndSettle();

    expect(find.text('1 catatan kehadiran'), findsOneWidget);
    expect(find.text('Hadir 0%'), findsWidgets);
    expect(find.byKey(const ValueKey('siswa-riwayat-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('siswa-riwayat-1')), findsNothing);
  });

  testWidgets('menampilkan keadaan kosong saat belum ada absensi',
      (tester) async {
    final repository = _FakeAbsensiSiswaRepository(const []);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada absensi'), findsOneWidget);
    expect(
      find.textContaining('setelah guru mengisi absensi'),
      findsOneWidget,
    );
  });
}
