import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/guru/absensi/absensi_page.dart';
import 'package:projek/guru/data/guru_repository.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/state/guru_providers.dart';

const _jadwal = JadwalGuru(
  id: 5,
  hari: 'senin',
  jamMulai: '07:00',
  jamSelesai: '08:30',
  ruang: 'R-1',
  kelas: KelasGuru(id: 10, namaKelas: '10-A'),
  mataPelajaran: MataPelajaranGuru(id: 1, nama: 'Matematika'),
);

class _FakeGuruRepository implements GuruRepository {
  _FakeGuruRepository({this.tersimpan = const []});

  final List<AbsensiGuru> tersimpan;
  final List<
      ({
        int jadwalId,
        DateTime tanggal,
        List<AbsensiItemGuru> items,
      })> kiriman = [];

  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async {
    return const [
      SiswaRingkasGuru(id: 100, nis: '2026001', nama: 'Andi Pratama'),
      SiswaRingkasGuru(id: 101, nis: '2026002', nama: 'Bunga Lestari'),
    ];
  }

  @override
  Future<List<AbsensiGuru>> absensi({
    required int jadwalId,
    required DateTime tanggal,
  }) async =>
      tersimpan;

  @override
  Future<List<AbsensiGuru>> simpanAbsensiBulk({
    required int jadwalId,
    required DateTime tanggal,
    required List<AbsensiItemGuru> items,
  }) async {
    kiriman.add((
      jadwalId: jadwalId,
      tanggal: tanggal,
      items: items,
    ));

    return [
      for (final item in items)
        AbsensiGuru(
          id: item.siswaId,
          jadwalId: jadwalId,
          siswaId: item.siswaId,
          tanggal: tanggal,
          status: item.status,
          keterangan: item.keterangan,
        ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(_FakeGuruRepository repository) {
  return ProviderScope(
    overrides: [
      guruRepositoryProvider.overrideWithValue(repository),
    ],
    child: const MaterialApp(
      home: AbsensiGuruPage(jadwal: _jadwal),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan siswa, mengubah status, dan menyimpan absensi',
      (tester) async {
    final repository = _FakeGuruRepository();

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.text('Bunga Lestari'), findsOneWidget);
    expect(find.text('2 siswa'), findsOneWidget);

    // Default semua hadir.
    final hadir = tester.widgetList<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Hadir'),
    );
    expect(hadir.every((chip) => chip.selected), isTrue);

    // Ubah status Bunga menjadi sakit dan isi keterangan.
    final chipSakit = find.widgetWithText(ChoiceChip, 'Sakit').at(1);
    await tester.ensureVisible(chipSakit);
    await tester.pumpAndSettle();
    await tester.tap(chipSakit);
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Demam');

    await tester.ensureVisible(find.text('Simpan Absensi'));
    await tester.tap(find.text('Simpan Absensi'));
    await tester.pumpAndSettle();

    expect(repository.kiriman, hasLength(1));

    final kiriman = repository.kiriman.single;
    expect(kiriman.jadwalId, 5);
    expect(kiriman.items, hasLength(2));
    expect(kiriman.items[0].siswaId, 100);
    expect(kiriman.items[0].status, StatusKehadiranGuru.hadir);
    expect(kiriman.items[1].siswaId, 101);
    expect(kiriman.items[1].status, StatusKehadiranGuru.sakit);
    expect(kiriman.items[1].keterangan, 'Demam');

    expect(find.text('Absensi berhasil disimpan.'), findsOneWidget);
  });

  testWidgets('memuat absensi lama sebagai isian awal', (tester) async {
    final repository = _FakeGuruRepository(
      tersimpan: [
        AbsensiGuru(
          id: 1,
          jadwalId: 5,
          siswaId: 100,
          tanggal: DateTime(2026, 12, 1),
          status: StatusKehadiranGuru.izin,
          keterangan: 'Izin keluarga',
        ),
      ],
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    final izin = tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Izin').first);
    expect(izin.selected, isTrue);

    expect(find.text('Izin keluarga'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong saat kelas tanpa siswa',
      (tester) async {
    // Kelas tanpa siswa memakai repository yang mengembalikan daftar kosong.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          guruRepositoryProvider.overrideWithValue(_KosongRepository()),
        ],
        child: const MaterialApp(
          home: AbsensiGuruPage(jadwal: _jadwal),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada siswa pada kelas ini.'), findsOneWidget);
  });
}

class _KosongRepository extends _FakeGuruRepository {
  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async => const [];
}
