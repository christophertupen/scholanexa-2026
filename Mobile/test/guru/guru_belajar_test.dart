import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/guru/belajar/belajar_page.dart';
import 'package:projek/guru/data/guru_repository.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/state/guru_providers.dart';

const _kelas = KelasGuru(id: 10, namaKelas: '10-A');
const _mapel = MataPelajaranGuru(id: 1, nama: 'Matematika');

class _FakeGuruRepository implements GuruRepository {
  int ubahMateriCalls = 0;
  int hapusMateriCalls = 0;
  int ubahTugasCalls = 0;
  int hapusTugasCalls = 0;
  int ubahBankSoalCalls = 0;

  String? lastJudulMateri;
  String? lastJudulTugas;
  String? lastJudulBankSoal;

  @override
  Future<GuruProfil> profil() async {
    return const GuruProfil(
      guruId: 1,
      nip: '1987654321',
      nama: 'Budi Santoso',
      mataPelajaran: [_mapel],
    );
  }

  @override
  Future<List<KelasDiampuGuru>> kelasDiampu() async {
    return const [
      KelasDiampuGuru(kelas: _kelas, mataPelajaran: [_mapel]),
    ];
  }

  @override
  Future<List<MateriGuru>> materi() async {
    return const [
      MateriGuru(
        id: 21,
        guruId: 1,
        mataPelajaranId: 1,
        kelasId: 10,
        judul: 'Aljabar Dasar',
        deskripsi: 'Ringkasan bentuk aljabar.',
        mataPelajaran: 'Matematika',
        kelas: '10-A',
        guru: 'Budi Santoso',
        filePath: '/uploads/materi/aljabar.pdf',
        fileName: 'aljabar.pdf',
      ),
    ];
  }

  @override
  Future<MateriGuru> ubahMateri({
    required int materiId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    dynamic berkas,
  }) async {
    ubahMateriCalls++;
    lastJudulMateri = judul;

    return MateriGuru(
      id: materiId,
      guruId: guruId,
      mataPelajaranId: mataPelajaranId,
      kelasId: kelasId,
      judul: judul,
      deskripsi: deskripsi,
      mataPelajaran: 'Matematika',
      kelas: '10-A',
      guru: 'Budi Santoso',
      filePath: '/uploads/materi/aljabar.pdf',
      fileName: 'aljabar.pdf',
    );
  }

  @override
  Future<void> hapusMateri(int materiId) async {
    hapusMateriCalls++;
  }

  @override
  Future<List<TugasGuru>> tugas() async {
    return [
      TugasGuru(
        id: 31,
        guruId: 1,
        mataPelajaranId: 1,
        kelasId: 10,
        judul: 'Latihan Bab 3',
        deskripsi: 'Kerjakan soal latihan.',
        mataPelajaran: 'Matematika',
        kelas: '10-A',
        guru: 'Budi Santoso',
        deadline: DateTime(2026, 12, 20, 23, 59),
        filePath: '/uploads/tugas/latihan.pdf',
        fileName: 'latihan.pdf',
      ),
    ];
  }

  @override
  Future<TugasGuru> detailTugas(int tugasId) async {
    return (await tugas()).first;
  }

  @override
  Future<TugasGuru> ubahTugas({
    required int tugasId,
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    dynamic berkas,
  }) async {
    ubahTugasCalls++;
    lastJudulTugas = judul;

    return TugasGuru(
      id: tugasId,
      guruId: guruId,
      mataPelajaranId: mataPelajaranId,
      kelasId: kelasId,
      judul: judul,
      deskripsi: deskripsi,
      mataPelajaran: 'Matematika',
      kelas: '10-A',
      guru: 'Budi Santoso',
      deadline: deadline,
    );
  }

  @override
  Future<void> hapusTugas(int tugasId) async {
    hapusTugasCalls++;
  }

  @override
  Future<List<BankSoalGuru>> bankSoal() async {
    return const [
      BankSoalGuru(
        id: 41,
        guruId: 1,
        mataPelajaranId: 1,
        judul: 'Paket SNBT 1',
        deskripsi: 'Paket soal penalaran umum.',
        mataPelajaran: 'Matematika',
        guru: 'Budi Santoso',
        filePath: '/uploads/bank-soal/snbt-1.pdf',
        fileName: 'snbt-1.pdf',
      ),
    ];
  }

  @override
  Future<BankSoalGuru> ubahBankSoal({
    required int bankSoalId,
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    dynamic berkas,
  }) async {
    ubahBankSoalCalls++;
    lastJudulBankSoal = judul;

    return BankSoalGuru(
      id: bankSoalId,
      guruId: guruId,
      mataPelajaranId: mataPelajaranId,
      judul: judul,
      deskripsi: deskripsi,
      mataPelajaran: 'Matematika',
      guru: 'Budi Santoso',
      filePath: '/uploads/bank-soal/snbt-1.pdf',
      fileName: 'snbt-1.pdf',
    );
  }

  @override
  Future<List<PengumpulanGuru>> pengumpulan({int? tugasId}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(GuruRepository repository) {
  return ProviderScope(
    overrides: [guruRepositoryProvider.overrideWithValue(repository)],
    child: const MaterialApp(home: Scaffold(body: BelajarGuruPage())),
  );
}

Future<void> _pilihMenu(WidgetTester tester, String aksi) async {
  await tester.tap(find.byIcon(Icons.more_vert).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(aksi).last);
  await tester.pumpAndSettle();
}

Future<void> _simpanPerubahan(WidgetTester tester) async {
  final tombol = find.text('Simpan Perubahan');

  await tester.dragUntilVisible(
    tombol,
    find.byType(ListView).last,
    const Offset(0, -250),
  );
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

void _siapkanLayar(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('mengubah materi dari daftar belajar', (tester) async {
    final repository = _FakeGuruRepository();
    _siapkanLayar(tester);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Aljabar Dasar'), findsOneWidget);

    await _pilihMenu(tester, 'Ubah materi');

    expect(find.text('Ubah Materi'), findsOneWidget);
    expect(find.text('Aljabar Dasar'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Aljabar Lanjut');
    await _simpanPerubahan(tester);

    expect(repository.ubahMateriCalls, 1);
    expect(repository.lastJudulMateri, 'Aljabar Lanjut');
    expect(find.text('Materi diperbarui.'), findsOneWidget);
  });

  testWidgets('menghapus materi dari daftar belajar', (tester) async {
    final repository = _FakeGuruRepository();
    _siapkanLayar(tester);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await _pilihMenu(tester, 'Hapus materi');
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(repository.hapusMateriCalls, 1);
    expect(find.text('Materi dihapus.'), findsOneWidget);
  });

  testWidgets('mengubah tugas dari daftar belajar', (tester) async {
    final repository = _FakeGuruRepository();
    _siapkanLayar(tester);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tugas'));
    await tester.pumpAndSettle();

    await _pilihMenu(tester, 'Ubah tugas');

    expect(find.text('Ubah Tugas'), findsOneWidget);
    expect(find.text('Latihan Bab 3'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Latihan Bab 4');
    await _simpanPerubahan(tester);

    expect(repository.ubahTugasCalls, 1);
    expect(repository.lastJudulTugas, 'Latihan Bab 4');
    expect(find.text('Tugas diperbarui.'), findsOneWidget);
  });

  testWidgets('menghapus tugas dari daftar belajar', (tester) async {
    final repository = _FakeGuruRepository();
    _siapkanLayar(tester);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tugas'));
    await tester.pumpAndSettle();

    await _pilihMenu(tester, 'Hapus tugas');
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(repository.hapusTugasCalls, 1);
    expect(find.text('Tugas dihapus.'), findsOneWidget);
  });

  testWidgets('mengubah bank soal tanpa mengganti berkas PDF', (tester) async {
    final repository = _FakeGuruRepository();
    _siapkanLayar(tester);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank Soal'));
    await tester.pumpAndSettle();

    await _pilihMenu(tester, 'Ubah bank soal');

    expect(find.text('Ubah Bank Soal'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Paket SNBT 2',
    );
    await _simpanPerubahan(tester);

    expect(repository.ubahBankSoalCalls, 1);
    expect(repository.lastJudulBankSoal, 'Paket SNBT 2');
    expect(find.text('Bank soal diperbarui.'), findsOneWidget);
  });
}
