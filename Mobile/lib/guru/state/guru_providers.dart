import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/files/berkas_picker.dart';
import '../../core/files/file_selector_berkas_picker.dart';
import '../../core/network/gql_client.dart';
import '../data/guru_repository.dart';
import '../models/guru_models.dart';

final guruRepositoryProvider = Provider<GuruRepository>((ref) {
  final api = ref.watch(apiClientProvider);

  return ApiGuruRepository(api, GqlClient(api));
});

/// Pemilih berkas untuk unggahan materi/tugas guru.
final guruPemilihBerkasProvider = Provider<PemilihBerkas>((ref) {
  return const FileSelectorPemilihBerkas();
});

final guruProfilProvider = FutureProvider.autoDispose<GuruProfil>((ref) {
  return ref.watch(guruRepositoryProvider).profil();
});

final kelasDiampuProvider =
    FutureProvider.autoDispose<List<KelasDiampuGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).kelasDiampu();
});

final jadwalGuruProvider = FutureProvider.autoDispose<List<JadwalGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).jadwal();
});

final siswaPerKelasProvider = FutureProvider.autoDispose
    .family<List<SiswaRingkasGuru>, int>((ref, kelasId) {
  return ref.watch(guruRepositoryProvider).siswaPerKelas(kelasId);
});

/// Absensi tersimpan untuk satu jadwal pada tanggal tertentu.
final absensiGuruProvider = FutureProvider.autoDispose
    .family<List<AbsensiGuru>, ({int jadwalId, DateTime tanggal})>(
        (ref, param) {
  return ref.watch(guruRepositoryProvider).absensi(
        jadwalId: param.jadwalId,
        tanggal: param.tanggal,
      );
});

/// Seluruh riwayat absensi satu jadwal untuk rekap kehadiran.
final riwayatAbsensiGuruProvider =
    FutureProvider.autoDispose.family<List<AbsensiGuru>, int>((ref, jadwalId) {
  return ref.watch(guruRepositoryProvider).riwayatAbsensi(jadwalId: jadwalId);
});

final materiGuruProvider = FutureProvider.autoDispose<List<MateriGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).materi();
});

final bankSoalGuruProvider =
    FutureProvider.autoDispose<List<BankSoalGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).bankSoal();
});

final tugasGuruProvider = FutureProvider.autoDispose<List<TugasGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).tugas();
});

final pengumpulanTugasProvider = FutureProvider.autoDispose
    .family<List<PengumpulanGuru>, int?>((ref, tugasId) {
  return ref.watch(guruRepositoryProvider).pengumpulan(tugasId: tugasId);
});

final nilaiGuruProvider = FutureProvider.autoDispose<List<NilaiGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).nilaiSemester();
});

final tahunAjaranGuruProvider =
    FutureProvider.autoDispose<List<TahunAjaranGuru>>((ref) {
  return ref.watch(guruRepositoryProvider).tahunAjaran();
});
