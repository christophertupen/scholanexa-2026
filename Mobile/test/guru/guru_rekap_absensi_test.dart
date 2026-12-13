import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/guru/absensi/rekap_absensi_page.dart';
import 'package:projek/guru/data/guru_repository.dart';
import 'package:projek/guru/jadwal/jadwal_page.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/state/guru_providers.dart';

const _kelas = KelasGuru(id: 10, namaKelas: '10-A');
const _mapel = MataPelajaranGuru(id: 1, nama: 'Matematika');
const _jadwal = JadwalGuru(
  id: 5,
  hari: 'senin',
  jamMulai: '07:00',
  jamSelesai: '08:30',
  ruang: 'R-1',
  kelas: _kelas,
  mataPelajaran: _mapel,
);

class _FakeGuruRepository implements GuruRepository {
  _FakeGuruRepository({this.riwayat = const [], this.jadwalRows = const []});

  final List<AbsensiGuru> riwayat;
  final List<JadwalGuru> jadwalRows;

  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async {
    return const [
      SiswaRingkasGuru(id: 100, nis: '2026001', nama: 'Andi Pratama'),
      SiswaRingkasGuru(id: 101, nis: '2026002', nama: 'Bunga Lestari'),
    ];
  }

  @override
  Future<List<AbsensiGuru>> riwayatAbsensi({required int jadwalId}) async =>
      riwayat;

  @override
  Future<List<JadwalGuru>> jadwal({String? hari}) async => jadwalRows;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(Widget halaman, GuruRepository repository) {
  return ProviderScope(
    overrides: [guruRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(home: halaman),
  );
}

AbsensiGuru _absen({
  required int id,
  required int siswaId,
  required DateTime tanggal,
  required StatusKehadiranGuru status,
}) {
  return AbsensiGuru(
    id: id,
    jadwalId: 5,
    siswaId: siswaId,
    tanggal: tanggal,
    status: status,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menghitung rekap per siswa dan menyaring per bulan',
      (tester) async {
    final repository = _FakeGuruRepository(
      riwayat: [
        _absen(
          id: 1,
          siswaId: 100,
          tanggal: DateTime(2026, 12, 1),
          status: StatusKehadiranGuru.hadir,
        ),
        _absen(
          id: 2,
          siswaId: 100,
          tanggal: DateTime(2026, 12, 2),
          status: StatusKehadiranGuru.hadir,
        ),
        _absen(
          id: 3,
          siswaId: 100,
          tanggal: DateTime(2026, 11, 20),
          status: StatusKehadiranGuru.sakit,
        ),
        _absen(
          id: 4,
          siswaId: 101,
          tanggal: DateTime(2026, 12, 1),
          status: StatusKehadiranGuru.hadir,
        ),
        _absen(
          id: 5,
          siswaId: 101,
          tanggal: DateTime(2026, 11, 21),
          status: StatusKehadiranGuru.alpa,
        ),
      ],
    );

    await tester.pumpWidget(
      _app(const RekapAbsensiGuruPage(jadwal: _jadwal), repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('Matematika • 10-A'), findsOneWidget);
    expect(find.text('5 catatan kehadiran'), findsOneWidget);
    expect(find.text('4 pertemuan'), findsOneWidget);

    final hadir = find.descendant(
      of: find.byKey(const Key('rekap-ringkasan-hadir')),
      matching: find.text('3'),
    );
    final alpa = find.descendant(
      of: find.byKey(const Key('rekap-ringkasan-alpa')),
      matching: find.text('1'),
    );
    expect(hadir, findsOneWidget);
    expect(alpa, findsOneWidget);

    final andi = find.byKey(const ValueKey('rekap-siswa-100'));
    final bunga = find.byKey(const ValueKey('rekap-siswa-101'));

    expect(
      find.descendant(of: andi, matching: find.text('Hadir 67%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bunga, matching: find.text('Hadir 50%')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('rekap-periode-2026-12')));
    await tester.pumpAndSettle();

    expect(find.text('3 catatan kehadiran'), findsOneWidget);
    expect(find.text('2 pertemuan'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('rekap-siswa-100')),
        matching: find.text('Hadir 100%'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('rekap-siswa-101')),
        matching: find.text('Hadir 100%'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tetap menampilkan siswa saat belum ada absensi', (tester) async {
    final repository = _FakeGuruRepository();

    await tester.pumpWidget(
      _app(const RekapAbsensiGuruPage(jadwal: _jadwal), repository),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Belum ada absensi tersimpan'), findsOneWidget);
    expect(find.text('Belum ada data'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('rekap-siswa-100')), findsOneWidget);
    expect(find.byKey(const ValueKey('rekap-siswa-101')), findsOneWidget);
  });

  testWidgets('kartu jadwal membuka halaman rekap absensi', (tester) async {
    const hari = [
      'senin',
      'selasa',
      'rabu',
      'kamis',
      'jumat',
      'sabtu',
      'minggu',
    ];
    final repository = _FakeGuruRepository(
      jadwalRows: [
        JadwalGuru(
          id: 5,
          hari: hari[DateTime.now().weekday - 1],
          jamMulai: '07:00',
          jamSelesai: '08:30',
          kelas: _kelas,
          mataPelajaran: _mapel,
          ruang: 'R-1',
        ),
      ],
    );

    await tester.pumpWidget(
      _app(const Scaffold(body: JadwalGuruPage()), repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rekap'));
    await tester.pumpAndSettle();

    expect(find.byType(RekapAbsensiGuruPage), findsOneWidget);
    expect(find.text('Rekap Absensi'), findsOneWidget);
  });
}
