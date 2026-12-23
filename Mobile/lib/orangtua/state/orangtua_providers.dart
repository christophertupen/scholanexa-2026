import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../shared/models/jadwal_item.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../../shared/absensi/absensi_item.dart';
import '../../core/network/gql_client.dart';
import '../data/orangtua_repository.dart';
import '../models/orangtua_models.dart';
import '../../shared/models/tagihan_item.dart';

final ortuRepositoryProvider = Provider<OrtuRepository>((ref) {
  final api = ref.watch(apiClientProvider);

  return ApiOrtuRepository(api, GqlClient(api));
});

final ortuProfilProvider = FutureProvider.autoDispose<ProfilOrtu>((ref) {
  return ref.watch(ortuRepositoryProvider).profil();
});

/// Anak yang sedang dilihat. `null` berarti anak pertama dari profil.
final anakTerpilihProvider = StateProvider<AnakOrtu?>((ref) => null);

final jadwalAnakProvider =
    FutureProvider.autoDispose.family<List<JadwalItem>, int>((ref, siswaId) {
  return ref.watch(ortuRepositoryProvider).jadwal(siswaId);
});

final nilaiAnakProvider = FutureProvider.autoDispose
    .family<List<NilaiSemesterItem>, int>((ref, siswaId) {
  return ref.watch(ortuRepositoryProvider).nilai(siswaId);
});

final absensiAnakProvider =
    FutureProvider.autoDispose.family<List<AbsensiItem>, int>((ref, siswaId) {
  return ref.watch(ortuRepositoryProvider).absensi(siswaId);
});

/// Seluruh tagihan anak yang tertaut ke akun orang tua.
final tagihanOrtuProvider =
    FutureProvider.autoDispose<List<TagihanItem>>((ref) {
  return ref.watch(ortuRepositoryProvider).tagihan();
});

/// Status pembayaran online (tanpa kunci rahasia apa pun).
final konfigurasiPembayaranProvider =
    FutureProvider.autoDispose<KonfigurasiPembayaran>((ref) {
  return ref.watch(ortuRepositoryProvider).konfigurasiPembayaran();
});
