import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';

/// Daftar siswa pada satu kelas yang diajar guru, lengkap dengan pencarian.
class DaftarSiswaPage extends ConsumerStatefulWidget {
  const DaftarSiswaPage({
    super.key,
    required this.kelas,
    this.mataPelajaran,
  });

  final KelasGuru kelas;
  final MataPelajaranGuru? mataPelajaran;

  @override
  ConsumerState<DaftarSiswaPage> createState() => _DaftarSiswaPageState();
}

class _DaftarSiswaPageState extends ConsumerState<DaftarSiswaPage> {
  final TextEditingController _cari = TextEditingController();
  String _kataKunci = '';

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muatUlang() async {
    ref.invalidate(siswaPerKelasProvider(widget.kelas.id));

    try {
      await ref.read(siswaPerKelasProvider(widget.kelas.id).future);
    } catch (_) {}
  }

  List<SiswaRingkasGuru> _saring(List<SiswaRingkasGuru> rows) {
    final kataKunci = _kataKunci.trim().toLowerCase();

    if (kataKunci.isEmpty) {
      return rows;
    }

    return rows
        .where(
          (siswa) =>
              siswa.nama.toLowerCase().contains(kataKunci) ||
              siswa.nis.toLowerCase().contains(kataKunci),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final siswaAsync = ref.watch(siswaPerKelasProvider(widget.kelas.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daftar Siswa'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: SafeArea(
        child: siswaAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          ),
          error: (error, _) => GuruErrorState(
            message: 'Daftar siswa belum dapat dimuat.',
            onRetry: () =>
                ref.invalidate(siswaPerKelasProvider(widget.kelas.id)),
          ),
          data: (rows) {
            final tersaring = _saring(rows);

            return RefreshIndicator(
              color: AppColors.blue,
              onRefresh: _muatUlang,
              child: ListView(
                key: const Key('daftar-siswa-scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                children: [
                  _KartuKelas(
                    kelas: widget.kelas,
                    mataPelajaran: widget.mataPelajaran,
                    jumlah: rows.length,
                  ),
                  if (rows.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      key: const Key('daftar-siswa-cari'),
                      controller: _cari,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) => setState(() => _kataKunci = value),
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau NIS',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _kataKunci.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Hapus pencarian',
                                onPressed: () {
                                  _cari.clear();
                                  setState(() => _kataKunci = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                        filled: true,
                        fillColor: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (rows.isEmpty)
                    const GuruEmptyState(
                      icon: Icons.groups_2_outlined,
                      title: 'Belum ada siswa',
                      message: 'Kelas ini belum memiliki siswa.',
                    )
                  else if (tersaring.isEmpty)
                    GuruEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Siswa tidak ditemukan',
                      message:
                          'Tidak ada siswa yang cocok dengan "$_kataKunci".',
                    )
                  else
                    for (var index = 0; index < tersaring.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.sm,
                        ),
                        child: _KartuSiswa(
                          nomor: index + 1,
                          siswa: tersaring[index],
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KartuKelas extends StatelessWidget {
  const _KartuKelas({
    required this.kelas,
    required this.mataPelajaran,
    required this.jumlah,
  });

  final KelasGuru kelas;
  final MataPelajaranGuru? mataPelajaran;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final keterangan = [
      kelas.namaKelas,
      if (mataPelajaran != null) mataPelajaran!.nama,
    ].join(' • ');

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.groups_2_rounded,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keterangan,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Daftar siswa kelas',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          StatusBadge(
            key: const Key('daftar-siswa-jumlah'),
            label: '$jumlah siswa',
            tone: StatusTone.info,
          ),
        ],
      ),
    );
  }
}

class _KartuSiswa extends StatelessWidget {
  const _KartuSiswa({required this.nomor, required this.siswa});

  final int nomor;
  final SiswaRingkasGuru siswa;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$nomor',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.blueSoft,
            child: Text(
              AppFormatters.inisial(siswa.nama),
              style: const TextStyle(
                color: AppColors.blue,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siswa.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'NIS ${siswa.nis}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
