import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Landingpage/state/providers.dart';
import '../../core/files/berkas_picker.dart';
import '../../core/files/file_selector_berkas_picker.dart';
import '../data/belajar_repository.dart';
import '../models/materi_item.dart';
import '../models/tugas_item.dart';

final belajarRepositoryProvider = Provider<BelajarRepository>((ref) {
  return ApiBelajarRepository(ref.watch(apiClientProvider));
});

/// Pemilih berkas diabstraksi agar test tidak memanggil plugin platform.
final pemilihBerkasProvider = Provider<PemilihBerkas>((ref) {
  return const FileSelectorPemilihBerkas();
});

final materiProvider = FutureProvider.autoDispose<List<MateriItem>>((ref) {
  return ref.watch(belajarRepositoryProvider).materi();
});

final tugasListProvider = FutureProvider.autoDispose<List<TugasItem>>((ref) {
  return ref.watch(belajarRepositoryProvider).tugas();
});
