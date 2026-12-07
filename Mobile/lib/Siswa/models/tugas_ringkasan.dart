/// Ringkasan tugas kelas siswa untuk kartu statistik beranda.
class TugasRingkasan {
  const TugasRingkasan({
    required this.total,
    required this.terkumpul,
  });

  /// Jumlah seluruh tugas kelas siswa.
  final int total;

  /// Jumlah tugas yang sudah dikumpulkan siswa.
  final int terkumpul;

  /// Tugas yang belum dikumpulkan; tidak pernah bernilai negatif.
  int get tertunda {
    final sisa = total - terkumpul;

    return sisa > 0 ? sisa : 0;
  }

  bool get kosong => total == 0;
}
