import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/shared/models/tagihan_item.dart';
import 'package:projek/siswa/data/tagihan_repository.dart';
import 'package:projek/siswa/state/tagihan_providers.dart';
import 'package:projek/siswa/tagihan/tagihan_page.dart';

class _FakeTagihanSiswaRepository implements TagihanSiswaRepository {
  _FakeTagihanSiswaRepository(this.rows);

  final List<TagihanItem> rows;
  int calls = 0;

  @override
  Future<List<TagihanItem>> tagihan() async {
    calls++;

    return rows;
  }
}

TagihanItem _tagihan({
  required int id,
  required String jenis,
  required int nominal,
  required String status,
  String? periode,
  DateTime? jatuhTempo,
  DateTime? paidAt,
}) {
  return TagihanItem(
    id: id,
    siswaId: 10,
    jenis: jenis,
    nominal: nominal,
    status: status,
    periode: periode,
    jatuhTempo: jatuhTempo,
    paidAt: paidAt,
  );
}

Widget _app(TagihanSiswaRepository repository) {
  return ProviderScope(
    overrides: [
      tagihanSiswaRepositoryProvider.overrideWithValue(repository),
    ],
    child: const MaterialApp(home: TagihanSiswaPage()),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan total, status, dan daftar tagihan', (tester) async {
    final repository = _FakeTagihanSiswaRepository([
      _tagihan(
        id: 1,
        jenis: 'spp',
        nominal: 250000,
        status: 'belum',
        periode: '2026-12',
        jatuhTempo: DateTime(2026, 12, 25),
      ),
      _tagihan(
        id: 2,
        jenis: 'buku',
        nominal: 100000,
        status: 'lunas',
        paidAt: DateTime(2026, 11, 5),
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('Total belum dibayar'), findsOneWidget);
    expect(find.text('Rp250.000'), findsWidgets);
    expect(find.text('Rp100.000'), findsOneWidget);
    expect(find.text('2 tagihan tercatat'), findsOneWidget);
    expect(find.text('Belum Dibayar'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);
    expect(find.text('SPP Desember 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('tagihan-siswa-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('tagihan-siswa-2')), findsOneWidget);
  });

  testWidgets('menampilkan keadaan lunas saat semua tagihan dibayar',
      (tester) async {
    final repository = _FakeTagihanSiswaRepository([
      _tagihan(
        id: 3,
        jenis: 'spp',
        nominal: 250000,
        status: 'lunas',
        periode: '2026-12',
        paidAt: DateTime(2026, 12, 2),
      ),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Semua tagihan lunas'), findsOneWidget);
    expect(find.byKey(const Key('tagihan-siswa-total')), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong saat belum ada tagihan',
      (tester) async {
    final repository = _FakeTagihanSiswaRepository(const []);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tagihan'), findsOneWidget);
    expect(
      find.textContaining('Tagihan SPP dan biaya sekolah'),
      findsOneWidget,
    );
  });
}
