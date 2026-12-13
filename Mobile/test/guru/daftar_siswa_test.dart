import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/guru/data/guru_repository.dart';
import 'package:projek/guru/jadwal/jadwal_page.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/siswa/daftar_siswa_page.dart';
import 'package:projek/guru/state/guru_providers.dart';

const _kelas = KelasGuru(id: 10, namaKelas: '10-A');
const _mapel = MataPelajaranGuru(id: 1, nama: 'Matematika');

const _siswa = [
  SiswaRingkasGuru(id: 100, nis: '2026001', nama: 'Andi Pratama'),
  SiswaRingkasGuru(id: 101, nis: '2026002', nama: 'Bunga Lestari'),
  SiswaRingkasGuru(id: 102, nis: '2026003', nama: 'Citra Dewi'),
];

class _FakeGuruRepository implements GuruRepository {
  _FakeGuruRepository({this.jadwalRows = const []});

  final List<JadwalGuru> jadwalRows;

  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async => _siswa;

  @override
  Future<List<JadwalGuru>> jadwal({String? hari}) async => jadwalRows;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(Widget halaman, {required GuruRepository repository}) {
  return ProviderScope(
    overrides: [
      guruRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(home: halaman),
  );
}

String _hariIni() {
  const hari = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu',
  ];

  return hari[DateTime.now().weekday - 1];
}

void main() {
  testWidgets('menampilkan daftar siswa dan menyaring berdasarkan nama/NIS',
      (tester) async {
    final repository = _FakeGuruRepository();

    await tester.pumpWidget(
      _app(
        const DaftarSiswaPage(kelas: _kelas, mataPelajaran: _mapel),
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10-A • Matematika'), findsOneWidget);
    expect(find.text('3 siswa'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.text('Bunga Lestari'), findsOneWidget);
    expect(find.text('Citra Dewi'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('daftar-siswa-cari')),
      'bunga',
    );
    await tester.pump();

    expect(find.text('Bunga Lestari'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsNothing);
    expect(find.text('Citra Dewi'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('daftar-siswa-cari')),
      '2026003',
    );
    await tester.pump();

    expect(find.text('Citra Dewi'), findsOneWidget);
    expect(find.text('Bunga Lestari'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('daftar-siswa-cari')),
      'tidak ada',
    );
    await tester.pump();

    expect(find.text('Siswa tidak ditemukan'), findsOneWidget);
  });

  testWidgets('jadwal guru membuka daftar siswa kelas', (tester) async {
    final repository = _FakeGuruRepository(
      jadwalRows: [
        JadwalGuru(
          id: 5,
          hari: _hariIni(),
          jamMulai: '07:00',
          jamSelesai: '08:30',
          kelas: _kelas,
          mataPelajaran: _mapel,
          ruang: 'R-1',
        ),
      ],
    );

    await tester.pumpWidget(
      _app(const Scaffold(body: JadwalGuruPage()), repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar siswa'));
    await tester.pumpAndSettle();

    expect(find.byType(DaftarSiswaPage), findsOneWidget);
    expect(find.text('10-A • Matematika'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsOneWidget);
  });
}
