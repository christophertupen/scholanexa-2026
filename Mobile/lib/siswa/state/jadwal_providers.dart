import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/network/gql_client.dart';
import '../data/jadwal_repository.dart';
import '../../shared/models/jadwal_item.dart';

final gqlClientProvider = Provider<GqlClient>((ref) {
  return GqlClient(ref.watch(apiClientProvider));
});

final jadwalRepositoryProvider = Provider<JadwalRepository>((ref) {
  return ApiJadwalRepository(ref.watch(gqlClientProvider));
});

/// Jadwal satu hari (`senin` ... `minggu`). Beranda dan tab Jadwal memakai
/// provider yang sama sehingga hari yang sama hanya diambil sekali.
final jadwalHariProvider =
    FutureProvider.autoDispose.family<List<JadwalItem>, String>(
  (ref, hari) {
    return ref.watch(jadwalRepositoryProvider).untukHari(hari);
  },
);
