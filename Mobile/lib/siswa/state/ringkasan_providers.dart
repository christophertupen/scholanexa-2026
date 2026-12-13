import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../data/nilai_repository.dart';
import '../data/tugas_repository.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../models/tugas_ringkasan.dart';

final tugasRepositoryProvider = Provider<TugasRepository>((ref) {
  return ApiTugasRepository(ref.watch(apiClientProvider));
});

final nilaiRepositoryProvider = Provider<NilaiRepository>((ref) {
  return ApiNilaiRepository(ref.watch(apiClientProvider));
});

/// Jumlah tugas kelas dan yang sudah dikumpulkan siswa.
final ringkasanTugasProvider =
    FutureProvider.autoDispose<TugasRingkasan>((ref) {
  return ref.watch(tugasRepositoryProvider).ringkasan();
});

final nilaiSemesterProvider =
    FutureProvider.autoDispose<List<NilaiSemesterItem>>((ref) {
  return ref.watch(nilaiRepositoryProvider).daftar();
});

/// Rata-rata dan predikat yang ditampilkan pada kartu beranda.
final ringkasanNilaiProvider =
    FutureProvider.autoDispose<RingkasanNilai>((ref) async {
  return RingkasanNilai.dari(await ref.watch(nilaiSemesterProvider.future));
});
