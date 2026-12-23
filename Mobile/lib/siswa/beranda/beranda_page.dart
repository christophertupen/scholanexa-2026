import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/jadwal_item.dart';
import '../../shared/models/tagihan_item.dart';
import '../absensi/absensi_page.dart';
import '../belajar/bank_soal_page.dart';
import '../state/jadwal_providers.dart';
import '../state/ringkasan_providers.dart';
import '../state/tagihan_providers.dart';
import '../tagihan/tagihan_page.dart';
import '../widgets/mapel_visual.dart';

/// Beranda siswa: sapaan, pengumuman, jadwal hari ini, dan ringkasan layanan.
class BerandaSiswaPage extends ConsumerStatefulWidget {
  const BerandaSiswaPage({
    super.key,
    required this.onOpenJadwal,
  });

  final VoidCallback onOpenJadwal;

  @override
  ConsumerState<BerandaSiswaPage> createState() => _BerandaSiswaPageState();
}

class _BerandaSiswaPageState extends ConsumerState<BerandaSiswaPage> {
  bool _pengingatAktif = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final hariIni = namaHariIndonesia(DateTime.now());
    final jadwal = ref.watch(jadwalHariProvider(hariIni));
    final tugas = ref.watch(ringkasanTugasProvider);
    final nilai = ref.watch(ringkasanNilaiProvider);
    final nama = user?.displayName ?? 'Siswa';
    final kelas = user?.kelas;
    final subjudul = [
      if (kelas != null && kelas.isNotEmpty) 'Kelas $kelas',
      AppConfig.schoolName,
    ].join(' • ');
    final (tugasValue, tugasCaption) = tugas.when(
      data: (ringkasan) => (
        '${ringkasan.tertunda} Tertunda',
        ringkasan.kosong ? 'Belum ada tugas' : 'dari ${ringkasan.total} tugas',
      ),
      loading: () => ('…', 'Memuat data'),
      error: (_, __) => ('—', 'Gagal dimuat'),
    );
    final (nilaiValue, nilaiCaption) = nilai.when(
      data: (ringkasan) => ringkasan.rataRata == null
          ? ('—', 'Belum ada nilai')
          : (
              '${AppFormatters.angka(ringkasan.rataRata!)} / '
                  '${ringkasan.predikat}',
              '${ringkasan.jumlah} mata pelajaran',
            ),
      loading: () => ('…', 'Memuat data'),
      error: (_, __) => ('—', 'Gagal dimuat'),
    );

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.coral,
        onRefresh: () async {
          ref.invalidate(jadwalHariProvider(hariIni));
          ref.invalidate(ringkasanTugasProvider);
          ref.invalidate(nilaiSemesterProvider);

          await Future.wait([
            _abaikanGagal(ref.read(jadwalHariProvider(hariIni).future)),
            _abaikanGagal(ref.read(ringkasanTugasProvider.future)),
            _abaikanGagal(ref.read(ringkasanNilaiProvider.future)),
          ]);
        },
        child: ListView(
          key: const Key('siswa-beranda-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            _Header(nama: nama, subjudul: subjudul),
            const SizedBox(height: AppSpacing.xl),
            const _AnnouncementCard(),
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(
              title: 'Aktivitas Hari Ini',
              actionLabel: 'Lihat jadwal',
              onAction: widget.onOpenJadwal,
            ),
            const SizedBox(height: AppSpacing.md),
            _JadwalSection(
              jadwal: jadwal,
              onRetry: () => ref.invalidate(jadwalHariProvider(hariIni)),
            ),
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader(title: 'Layanan & Status'),
            const SizedBox(height: AppSpacing.md),
            _ReminderCard(
              aktif: _pengingatAktif,
              onChanged: (value) => setState(() => _pengingatAktif = value),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            const _SppCard(),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Tugas & PR',
                    value: tugasValue,
                    caption: tugasCaption,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _StatCard(
                    label: 'Rata-rata Nilai',
                    value: nilaiValue,
                    caption: nilaiCaption,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    label: 'Absensi',
                    icon: Icons.fact_check_outlined,
                    color: AppColors.green,
                    colorSoft: AppColors.greenSoft,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AbsensiSiswaPage(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _QuickAction(
                    label: 'Bank Soal',
                    icon: Icons.quiz_outlined,
                    color: AppColors.blue,
                    colorSoft: AppColors.blueSoft,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BankSoalSiswaPage(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {
      // Kegagalan ditampilkan oleh masing-masing kartu.
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.nama, required this.subjudul});

  final String nama;
  final String subjudul;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $nama 👋',
                key: const Key('beranda-greeting'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(subjudul, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        AppAvatar(name: nama, size: 46, showOnlineDot: true),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.amber.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.amber,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'PENGUMUMAN UTS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.amberDeep,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Jadwal dan Tata Tertib Ujian Telah Dirilis',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Harap periksa nomor meja dan alokasi ruang ujian pada menu '
            'jadwal.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}

class _JadwalSection extends StatelessWidget {
  const _JadwalSection({required this.jadwal, required this.onRetry});

  final AsyncValue<List<JadwalItem>> jadwal;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return jadwal.when(
      loading: () => const _JadwalLoading(),
      error: (_, __) => _JadwalError(onRetry: onRetry),
      data: (items) {
        if (items.isEmpty) {
          return const _JadwalEmpty();
        }

        final now = DateTime.now();

        return Column(
          key: const Key('beranda-jadwal-list'),
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm + 2),
              _JadwalTile(item: items[index], now: now),
            ],
          ],
        );
      },
    );
  }
}

class _JadwalTile extends StatelessWidget {
  const _JadwalTile({required this.item, required this.now});

  final JadwalItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final visual = mapelVisual(item.mataPelajaran);
    final keterangan = [
      '${item.jamMulai} - ${item.jamSelesai}',
      if (item.ruang != null && item.ruang!.isNotEmpty) item.ruang!,
    ].join(' • ');

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: visual.$3,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(visual.$1, size: 23, color: visual.$2),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.mataPelajaran,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  keterangan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StatusJadwalBadge(item: item, now: now),
        ],
      ),
    );
  }
}

class _StatusJadwalBadge extends StatelessWidget {
  const _StatusJadwalBadge({required this.item, required this.now});

  final JadwalItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final status = statusJadwal(
      jamMulai: item.jamMulai,
      jamSelesai: item.jamSelesai,
      sekarang: now,
    );

    return switch (status) {
      StatusJadwal.selesai => const StatusBadge(
          label: 'Selesai',
          tone: StatusTone.success,
        ),
      StatusJadwal.berlangsung => const StatusBadge(
          label: 'Berlangsung',
          tone: StatusTone.warning,
          showDot: true,
        ),
      StatusJadwal.akanDatang => StatusBadge(
          label: '${item.jamMulai} WIB',
          tone: StatusTone.info,
        ),
    };
  }
}

class _JadwalLoading extends StatelessWidget {
  const _JadwalLoading();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.coral,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            'Memuat jadwal hari ini...',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _JadwalError extends StatelessWidget {
  const _JadwalError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: Border.all(color: AppColors.red.withOpacity(0.2)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 22,
            color: AppColors.red,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal belum bisa dimuat.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Periksa koneksi lalu coba lagi.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JadwalEmpty extends StatelessWidget {
  const _JadwalEmpty();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              size: 22,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tidak ada jadwal hari ini.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Jadwal kelasmu akan muncul di sini.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.aktif, required this.onChanged});

  final bool aktif;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengingat Jadwal & Tugas',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kirim alarm 15 menit sebelum kelas',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Switch(
            key: const Key('pengingat-switch'),
            value: aktif,
            onChanged: onChanged,
            activeColor: AppColors.coral,
          ),
        ],
      ),
    );
  }
}

class _SppCard extends ConsumerWidget {
  const _SppCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagihan = ref.watch(tagihanSiswaProvider);
    final sekarang = DateTime.now();
    final periode = '${sekarang.year}-'
        '${sekarang.month.toString().padLeft(2, '0')}';
    final spp = tagihan.maybeWhen(
      data: (rows) => _sppPeriode(rows, periode),
      orElse: () => null,
    );
    final memuat = tagihan.isLoading;
    final (StatusTone? tone, String? label) = switch (spp) {
      final item? => item.lunas
          ? (StatusTone.success, 'Lunas')
          : item.terlambat
              ? (StatusTone.danger, 'Terlambat')
              : (StatusTone.warning, 'Belum Dibayar'),
      null => memuat
          ? (null, null)
          : tagihan.hasError
              ? (StatusTone.neutral, 'Gagal dimuat')
              : (StatusTone.neutral, 'Tidak ada'),
    };

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TagihanSiswaPage()),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 20,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status SPP Bulan Ini',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  memuat
                      ? 'Memuat status tagihan...'
                      : 'Periode ${AppFormatters.bulanTahun(sekarang)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (label != null) ...[
            const SizedBox(width: AppSpacing.sm),
            StatusBadge(label: label, tone: tone ?? StatusTone.neutral),
          ],
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }

  static TagihanItem? _sppPeriode(List<TagihanItem> rows, String periode) {
    for (final item in rows) {
      if (item.jenis == 'spp' && item.periode == periode) {
        return item;
      }
    }

    return null;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
  });

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.colorSoft,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color colorSoft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colorSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
