import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../shared/absensi/absensi_item.dart';
import '../data/absensi_repository.dart';

final absensiSiswaRepositoryProvider = Provider<AbsensiSiswaRepository>((ref) {
  return ApiAbsensiSiswaRepository(ref.watch(apiClientProvider));
});

/// Riwayat absensi siswa yang sedang login; backend memfilter berdasarkan token.
final absensiSiswaProvider =
    FutureProvider.autoDispose<List<AbsensiItem>>((ref) {
  return ref.watch(absensiSiswaRepositoryProvider).riwayat();
});
