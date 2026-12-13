import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/guru/data/guru_repository.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/nilai/nilai_page.dart';
import 'package:projek/guru/state/guru_providers.dart';
import 'package:projek/core/files/berkas_picker.dart';

class _FakeGuruRepository implements GuruRepository {
  int simpanCalls = 0;
  int ubahCalls = 0;
  String? lastStatusLulus;

  @override
  Future<GuruProfil> profil() async {
    return const GuruProfil(
      guruId: 1,
      nip: '1987654321',
      nama: 'Budi Santoso',
      mataPelajaran: [MataPelajaranGuru(id: 1, nama: 'Matematika')],
    );
  }

  @override
  Future<List<KelasDiampuGuru>> kelasDiampu() async {
    return const [
      KelasDiampuGuru(
        kelas: KelasGuru(id: 10, namaKelas: '10-A'),
        mataPelajaran: [MataPelajaranGuru(id: 1, nama: 'Matematika')],
      ),
    ];
  }

  @override
  Future<List<JadwalGuru>> jadwal({String? hari}) async => const [];

  @override
  Future<List<SiswaRingkasGuru>> siswaPerKelas(int kelasId) async {
    return const [
      SiswaRingkasGuru(id: 100, nis: '2026001', nama: 'Andi Pratama'),
      SiswaRingkasGuru(id: 101, nis: '2026002', nama: 'Bunga Lestari'),
    ];
  }

  @override
  Future<List<MateriGuru>> materi() async => const [];

  @override
  Future<List<AbsensiGuru>> absensi({
    required int jadwalId,
    required DateTime tanggal,
  }) async =>
      const [];

  @override
  Future<List<AbsensiGuru>> riwayatAbsensi({required int jadwalId}) async =>
      const [];

  @override
  Future<List<AbsensiGuru>> simpanAbsensiBulk({
    required int jadwalId,
    required DateTime tanggal,
    required List<AbsensiItemGuru> items,
  }) async =>
      const [];

  @override
  Future<List<BankSoalGuru>> bankSoal() async => const [];

  @override
  Future<BankSoalGuru> buatBankSoal({
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    BerkasTerpilih? berkas,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<BankSoalGuru> ubahBankSoal({
    required int bankSoalId,
    required int guruId,
    required int mataPelajaranId,
    required String judul,
    required String deskripsi,
    dynamic berkas,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> hapusBankSoal(int bankSoalId) async {}

  @override
  Future<MateriGuru> buatMateri({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    String? deskripsi,
    dynamic berkas,
  }) {
    throw UnimplementedError();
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
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> hapusMateri(int materiId) async {}

  @override
  Future<List<TugasGuru>> tugas() async => const [];

  @override
  Future<TugasGuru> detailTugas(int tugasId) {
    throw UnimplementedError();
  }

  @override
  Future<TugasGuru> buatTugas({
    required int guruId,
    required int mataPelajaranId,
    required int kelasId,
    required String judul,
    required DateTime deadline,
    String? deskripsi,
    dynamic berkas,
  }) {
    throw UnimplementedError();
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
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> hapusTugas(int tugasId) async {}

  @override
  Future<List<PengumpulanGuru>> pengumpulan({int? tugasId}) async => const [];

  @override
  Future<PengumpulanGuru> nilaiTugas({
    required int pengumpulanId,
    required double nilai,
    String? catatan,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<NilaiGuru>> nilaiSemester() async {
    return const [
      NilaiGuru(
        id: 7,
        siswaId: 100,
        mataPelajaranId: 1,
        kelasId: 10,
        tahunAjaranId: 1,
        semester: 'ganjil',
        siswa: 'Andi Pratama',
        mataPelajaran: 'Matematika',
        kelas: '10-A',
        tahunAjaran: '2026/2027',
        nilai: 88,
        statusLulus: 'lulus',
      ),
    ];
  }

  @override
  Future<NilaiGuru> simpanNilai({
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  }) async {
    simpanCalls++;
    lastStatusLulus = statusLulus;

    return NilaiGuru(
      id: 99,
      siswaId: siswaId,
      mataPelajaranId: mataPelajaranId,
      kelasId: kelasId,
      tahunAjaranId: tahunAjaranId,
      semester: semester,
      siswa: 'Siswa',
      mataPelajaran: 'Matematika',
      kelas: '10-A',
      tahunAjaran: '2026/2027',
      nilai: nilai,
      statusLulus: statusLulus,
    );
  }

  @override
  Future<NilaiGuru> ubahNilai({
    required int nilaiId,
    required int siswaId,
    required int mataPelajaranId,
    required int guruId,
    required int kelasId,
    required int tahunAjaranId,
    required String semester,
    required double nilai,
    String? catatan,
    String? statusLulus,
  }) async {
    ubahCalls++;
    lastStatusLulus = statusLulus;

    return NilaiGuru(
      id: nilaiId,
      siswaId: siswaId,
      mataPelajaranId: mataPelajaranId,
      kelasId: kelasId,
      tahunAjaranId: tahunAjaranId,
      semester: semester,
      siswa: 'Siswa',
      mataPelajaran: 'Matematika',
      kelas: '10-A',
      tahunAjaran: '2026/2027',
      nilai: nilai,
      statusLulus: statusLulus,
    );
  }

  @override
  Future<List<TahunAjaranGuru>> tahunAjaran() async {
    return const [
      TahunAjaranGuru(
        id: 1,
        tahunAjaran: '2026/2027',
        isActive: true,
      ),
    ];
  }
}

void main() {
  testWidgets('Nilai guru menampilkan siswa dan menyimpan nilai baru',
      (tester) async {
    final repository = _FakeGuruRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          guruRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(body: NilaiGuruPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.text('Bunga Lestari'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    expect(find.text('Lulus'), findsOneWidget);

    await tester.ensureVisible(find.text('Bunga Lestari'));
    await tester.tap(find.text('Bunga Lestari'));
    await tester.pumpAndSettle();

    expect(find.text('Nilai Bunga Lestari'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '76');
    await tester.tap(find.byKey(const Key('nilai-status-kelulusan')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum Lulus').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(repository.simpanCalls, 1);
    expect(repository.lastStatusLulus, 'tidak_lulus');
    expect(find.text('Nilai Bunga Lestari berhasil disimpan.'), findsOneWidget);
  });
}
