import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../shared/models/tagihan_item.dart';
import '../data/tagihan_repository.dart';

final tagihanSiswaRepositoryProvider = Provider<TagihanSiswaRepository>((ref) {
  return ApiTagihanSiswaRepository(ref.watch(apiClientProvider));
});

/// Seluruh tagihan siswa yang sedang login.
final tagihanSiswaProvider =
    FutureProvider.autoDispose<List<TagihanItem>>((ref) {
  return ref.watch(tagihanSiswaRepositoryProvider).tagihan();
});
