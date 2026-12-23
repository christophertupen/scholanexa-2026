import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/tagihan_item.dart';
import '../state/orangtua_providers.dart';
import '../widgets/ortu_header.dart';
import 'pembayaran_midtrans_page.dart';

/// Tab Tagihan Orang Tua: daftar tagihan aktif dan riwayat transaksi.
class TagihanOrtuPage extends ConsumerStatefulWidget {
  const TagihanOrtuPage({super.key});

  @override
  ConsumerState<TagihanOrtuPage> createState() => _TagihanOrtuPageState();
}

class _TagihanOrtuPageState extends ConsumerState<TagihanOrtuPage> {
  int _tab = 0;
  final Set<int> _dipilih = {};
  bool _memproses = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(tagihanOrtuProvider);
    final konfigurasi = ref.watch(konfigurasiPembayaranProvider).valueOrNull;
    // Selama konfigurasi belum termuat, izinkan percobaan bayar; backend tetap
    // menolak dengan pesan jelas bila Midtrans belum dikonfigurasi.
    final pembayaranOnline = konfigurasi?.enabled ?? true;
    final aktif = async.maybeWhen(
      data: (rows) => rows.where((item) => !item.lunas).toList(growable: false),
      orElse: () => const <TagihanItem>[],
    );

    return SafeArea(
      child: Column(
        children: [
          OrtuHeader(
            title: 'Pembayaran',
            subtitle: 'Tagihan dan riwayat pembayaran anak Anda.',
            action: IconButton(
              tooltip: 'Muat ulang tagihan',
              onPressed: () => ref.invalidate(tagihanOrtuProvider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          _TabPembayaran(
            aktif: _tab == 0,
            jumlahAktif: aktif.length,
            onPilih: (tab) => setState(() => _tab = tab),
          ),
          Expanded(
            child: async.when(
              loading: () =>
                  const LoadingView(message: 'Memuat tagihan sekolah...'),
              error: (error, _) => Center(
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Tagihan belum dapat dimuat',
                  description: 'Periksa koneksi lalu coba lagi.',
                  action: OutlinedButton.icon(
                    onPressed: () => ref.invalidate(tagihanOrtuProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba lagi'),
                  ),
                ),
              ),
              data: (rows) => _isi(rows, pembayaranOnline: pembayaranOnline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi(List<TagihanItem> rows, {required bool pembayaranOnline}) {
    final aktif = rows.where((item) => !item.lunas).toList()
      ..sort((a, b) {
        final kiri = a.jatuhTempo ?? DateTime(2100);
        final kanan = b.jatuhTempo ?? DateTime(2100);

        return kiri.compareTo(kanan);
      });
    final idsAktif = aktif.map((item) => item.id).toSet();
    final dipilih = _dipilih.where(idsAktif.contains).toSet();
    final total = aktif
        .where((item) => dipilih.contains(item.id))
        .fold<int>(0, (jumlah, item) => jumlah + item.nominal);

    final transaksi = <TransaksiPembayaranItem>[];

    for (final tagihan in rows) {
      transaksi.addAll(tagihan.transaksi);
    }

    transaksi.sort((a, b) {
      final kiri = a.createdAt ?? DateTime(1970);
      final kanan = b.createdAt ?? DateTime(1970);

      return kanan.compareTo(kiri);
    });

    final tagihanPerId = {for (final item in rows) item.id: item};

    return Column(
      children: [
        if (!pembayaranOnline) const _PemberitahuanPembayaran(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.purple,
            onRefresh: () async {
              ref.invalidate(tagihanOrtuProvider);
              await _abaikanGagal(ref.read(tagihanOrtuProvider.future));
            },
            child: _tab == 0
                ? (aktif.isEmpty
                    ? _kosongAktif()
                    : ListView.separated(
                        key: const Key('daftar-tagihan-aktif'),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.md,
                          AppSpacing.page,
                          AppSpacing.xl,
                        ),
                        itemCount: aktif.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final item = aktif[index];

                          return _KartuTagihan(
                            key: Key('tagihan-${item.id}'),
                            item: item,
                            dipilih: dipilih.contains(item.id),
                            onToggle: () => _toggle(item.id),
                            onDetail: () => _rincianTagihan(item),
                            onLanjutkan: item.transaksiBerjalan == null
                                ? null
                                : () => _lanjutkan(item.transaksiBerjalan!),
                          );
                        },
                      ))
                : (transaksi.isEmpty
                    ? _kosongRiwayat()
                    : ListView.separated(
                        key: const Key('daftar-riwayat'),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.md,
                          AppSpacing.page,
                          AppSpacing.xl,
                        ),
                        itemCount: transaksi.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final item = transaksi[index];

                          return _KartuRiwayat(
                            transaksi: item,
                            judul: _judulTransaksi(item, tagihanPerId),
                            namaAnak: _anakTransaksi(item, tagihanPerId),
                            onTap: () => _rincianTransaksi(
                              item,
                              tagihanPerId,
                            ),
                          );
                        },
                      )),
          ),
        ),
        if (_tab == 0 && dipilih.isNotEmpty)
          _BarPembayaran(
            jumlah: dipilih.length,
            total: total,
            memproses: _memproses,
            aktif: pembayaranOnline,
            onBayar: () => _bayar(dipilih),
          ),
      ],
    );
  }

  Widget _kosongAktif() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: AppSpacing.xxl),
        EmptyState(
          icon: Icons.task_alt_rounded,
          title: 'Semua tagihan lunas',
          description: 'Tidak ada tagihan yang perlu dibayar saat ini.',
        ),
      ],
    );
  }

  Widget _kosongRiwayat() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: AppSpacing.xxl),
        EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Belum ada transaksi',
          description:
              'Riwayat pembayaran akan muncul setelah Anda membayar tagihan.',
        ),
      ],
    );
  }

  void _toggle(int id) {
    setState(() {
      if (!_dipilih.add(id)) {
        _dipilih.remove(id);
      }
    });
  }

  String _judulTransaksi(
    TransaksiPembayaranItem transaksi,
    Map<int, TagihanItem> tagihanPerId,
  ) {
    if (transaksi.tagihanIds.length == 1) {
      return tagihanPerId[transaksi.tagihanIds.first]?.judul ??
          'Pembayaran sekolah';
    }

    return 'Pembayaran ${transaksi.tagihanIds.length} tagihan';
  }

  String _anakTransaksi(
    TransaksiPembayaranItem transaksi,
    Map<int, TagihanItem> tagihanPerId,
  ) {
    final nama = <String>{};

    for (final id in transaksi.tagihanIds) {
      final tagihan = tagihanPerId[id];

      if (tagihan != null) {
        nama.add(tagihan.siswaNama);
      }
    }

    return nama.join(' • ');
  }

  Future<void> _bayar(Set<int> ids) async {
    if (ids.isEmpty || _memproses) {
      return;
    }

    setState(() => _memproses = true);

    try {
      final hasil = await ref
          .read(ortuRepositoryProvider)
          .checkout(ids.toList(growable: false));

      if (!mounted) {
        return;
      }

      if (hasil.redirectUrl.isEmpty) {
        throw const ApiException(
          message: 'Halaman pembayaran belum tersedia. Coba lagi.',
        );
      }

      final konfigurasi =
          ref.read(konfigurasiPembayaranProvider).valueOrNull;
      final selesai = await ref.read(pembayaranLauncherProvider).buka(
            context,
            url: hasil.redirectUrl,
            orderId: hasil.orderId,
            finishRedirectUrl: konfigurasi?.finishRedirectUrl,
            sandbox: konfigurasi != null && !konfigurasi.isProduction,
          );

      ref.invalidate(tagihanOrtuProvider);

      if (!mounted) {
        return;
      }

      setState(_dipilih.clear);
      _pesan(
        selesai
            ? 'Pembayaran diproses. Status tagihan diperbarui otomatis '
                'setelah konfirmasi Midtrans.'
            : 'Pembayaran belum diselesaikan. Anda dapat melanjutkannya nanti.',
      );
    } on ApiException catch (error) {
      if (mounted) {
        showAppErrorDialog(
          context,
          title: 'Pembayaran Gagal',
          message: error.message,
        );
      }
    } catch (_) {
      if (mounted) {
        showAppErrorDialog(
          context,
          title: 'Pembayaran Gagal',
          message: 'Pembayaran belum berhasil diproses. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _memproses = false);
      }
    }
  }

  Future<void> _lanjutkan(TransaksiPembayaranItem transaksi) async {
    final url = transaksi.redirectUrl;

    if (url == null || url.isEmpty) {
      showAppErrorDialog(
        context,
        title: 'Pembayaran Gagal',
        message: 'Tautan pembayaran tidak tersedia. Buat pembayaran baru.',
      );

      return;
    }

    final konfigurasi = ref.read(konfigurasiPembayaranProvider).valueOrNull;
    final selesai = await ref.read(pembayaranLauncherProvider).buka(
          context,
          url: url,
          orderId: transaksi.orderId,
          finishRedirectUrl: konfigurasi?.finishRedirectUrl,
          sandbox: konfigurasi != null && !konfigurasi.isProduction,
        );

    ref.invalidate(tagihanOrtuProvider);

    if (mounted && selesai) {
      _pesan(
        'Pembayaran diproses. Status tagihan diperbarui otomatis '
        'setelah konfirmasi Midtrans.',
      );
    }
  }

  Future<void> _rincianTagihan(TagihanItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _RincianTagihanSheet(
        item: item,
        onBayar: item.lunas
            ? null
            : () {
                Navigator.of(context).pop();
                setState(() => _dipilih.add(item.id));
              },
      ),
    );
  }

  Future<void> _rincianTransaksi(
    TransaksiPembayaranItem transaksi,
    Map<int, TagihanItem> tagihanPerId,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _RincianTransaksiSheet(
        transaksi: transaksi,
        tagihan: [
          for (final id in transaksi.tagihanIds)
            if (tagihanPerId[id] != null) tagihanPerId[id]!,
        ],
        onLanjutkan: transaksi.pending && transaksi.redirectUrl != null
            ? () {
                Navigator.of(context).pop();
                _lanjutkan(transaksi);
              }
            : null,
      ),
    );
  }

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  static Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {}
  }
}

class _TabPembayaran extends StatelessWidget {
  const _TabPembayaran({
    required this.aktif,
    required this.jumlahAktif,
    required this.onPilih,
  });

  final bool aktif;
  final int jumlahAktif;
  final ValueChanged<int> onPilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _TabItem(
            key: const Key('tab-tagihan-aktif'),
            label: 'Tagihan Aktif',
            badge: jumlahAktif,
            terpilih: aktif,
            onTap: () => onPilih(0),
          ),
          _TabItem(
            key: const Key('tab-riwayat'),
            label: 'Riwayat Transaksi',
            terpilih: !aktif,
            onTap: () => onPilih(1),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.label,
    required this.terpilih,
    required this.onTap,
    this.badge,
  });

  final String label;
  final bool terpilih;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final warna = terpilih ? AppColors.coral : AppColors.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: warna,
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.coralSoft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.coralDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                height: 3,
                decoration: BoxDecoration(
                  color: terpilih ? AppColors.coral : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuTagihan extends StatelessWidget {
  const _KartuTagihan({
    super.key,
    required this.item,
    required this.dipilih,
    required this.onToggle,
    required this.onDetail,
    this.onLanjutkan,
  });

  final TagihanItem item;
  final bool dipilih;
  final VoidCallback onToggle;
  final VoidCallback onDetail;
  final VoidCallback? onLanjutkan;

  @override
  Widget build(BuildContext context) {
    final (tone, label) = _status(item);

    return AppCard(
      onTap: onToggle,
      padding: const EdgeInsets.all(AppSpacing.md),
      border: Border.all(
        color: dipilih ? AppColors.coral : AppColors.border,
        width: dipilih ? 1.6 : 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  dipilih
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  key: Key('pilih-tagihan-${item.id}'),
                  color: dipilih ? AppColors.coral : AppColors.textTertiary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.judul,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.siswaKelas.isEmpty
                          ? item.siswaNama
                          : '${item.siswaNama} (Kelas ${item.siswaKelas})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blue,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: item.terlambat
                              ? AppColors.red
                              : AppColors.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.jatuhTempo == null
                              ? 'Tanpa jatuh tempo'
                              : 'Jatuh tempo: '
                                  '${AppFormatters.tanggal(item.jatuhTempo!)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: item.terlambat
                                ? AppColors.red
                                : AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(label: label, tone: tone),
                  const SizedBox(height: 6),
                  Text(
                    AppFormatters.rupiah(item.nominal),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kode: #${item.kode}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onDetail,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.coral,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Rincian Biaya',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 16),
                  ],
                ),
              ),
            ],
          ),
          if (onLanjutkan != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onLanjutkan,
                icon: const Icon(Icons.play_circle_outline_rounded, size: 16),
                label: const Text('Lanjutkan pembayaran'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.blue,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KartuRiwayat extends StatelessWidget {
  const _KartuRiwayat({
    required this.transaksi,
    required this.judul,
    required this.namaAnak,
    required this.onTap,
  });

  final TransaksiPembayaranItem transaksi;
  final String judul;
  final String namaAnak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = transaksi.lunas
        ? StatusTone.success
        : transaksi.gagal
            ? StatusTone.danger
            : StatusTone.warning;
    final tanggal = transaksi.paidAt ?? transaksi.createdAt;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                if (namaAnak.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    namaAnak,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.blue,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  '${transaksi.metodeLabel}'
                  '${tanggal == null ? '' : ' • ${AppFormatters.tanggal(tanggal)}'}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(label: transaksi.statusLabel, tone: tone),
              const SizedBox(height: 6),
              Text(
                AppFormatters.rupiah(transaksi.grossAmount),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PemberitahuanPembayaran extends StatelessWidget {
  const _PemberitahuanPembayaran();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('pembayaran-nonaktif'),
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.creamBorder),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.amberDeep,
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Pembayaran online belum aktif. Tagihan tetap dapat dilihat, '
              'tetapi pembayaran Midtrans belum dikonfigurasi admin sekolah.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.amberDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarPembayaran extends StatelessWidget {
  const _BarPembayaran({
    required this.jumlah,
    required this.total,
    required this.memproses,
    required this.aktif,
    required this.onBayar,
  });

  final int jumlah;
  final int total;
  final bool memproses;
  final bool aktif;
  final VoidCallback onBayar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Dipilih ($jumlah Tagihan)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.rupiah(total),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                    ),
                  ],
                ),
              ),
              const StatusBadge(
                label: 'Bebas Biaya Admin',
                tone: StatusTone.success,
                icon: Icons.verified_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            key: const Key('bayar-tagihan'),
            label: memproses
                ? 'Memproses...'
                : (aktif
                    ? 'Bayar Tagihan Sekarang'
                    : 'Pembayaran Online Belum Aktif'),
            icon: Icons.account_balance_wallet_outlined,
            loading: memproses,
            onPressed: aktif ? onBayar : null,
          ),
          if (!aktif) ...[
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Hubungi admin sekolah untuk mengaktifkan pembayaran online.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RincianTagihanSheet extends StatelessWidget {
  const _RincianTagihanSheet({required this.item, this.onBayar});

  final TagihanItem item;
  final VoidCallback? onBayar;

  @override
  Widget build(BuildContext context) {
    final (tone, label) = _status(item);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Rincian Biaya',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                ),
                StatusBadge(label: label, tone: tone),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${item.judul} • ${item.siswaNama}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _BarisRincian(label: 'Kode tagihan', nilai: '#${item.kode}'),
            _BarisRincian(
              label: 'Jatuh tempo',
              nilai: item.jatuhTempo == null
                  ? '—'
                  : AppFormatters.tanggal(item.jatuhTempo!),
            ),
            if (item.paidAt != null)
              _BarisRincian(
                label: 'Tanggal bayar',
                nilai: AppFormatters.tanggal(item.paidAt!),
              ),
            const Divider(height: AppSpacing.xl),
            _BarisRincian(
              label: 'Nominal tagihan',
              nilai: AppFormatters.rupiah(item.nominal),
            ),
            const _BarisRincian(
              label: 'Biaya admin',
              nilai: 'Rp0',
            ),
            const SizedBox(height: AppSpacing.xs),
            _BarisRincian(
              label: 'Total pembayaran',
              nilai: AppFormatters.rupiah(item.nominal),
              tebal: true,
            ),
            if (onBayar != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Pilih dan Bayar Tagihan',
                icon: Icons.check_circle_outline_rounded,
                onPressed: onBayar,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RincianTransaksiSheet extends StatelessWidget {
  const _RincianTransaksiSheet({
    required this.transaksi,
    required this.tagihan,
    this.onLanjutkan,
  });

  final TransaksiPembayaranItem transaksi;
  final List<TagihanItem> tagihan;
  final VoidCallback? onLanjutkan;

  @override
  Widget build(BuildContext context) {
    final tone = transaksi.lunas
        ? StatusTone.success
        : transaksi.gagal
            ? StatusTone.danger
            : StatusTone.warning;
    final tanggal = transaksi.paidAt ?? transaksi.createdAt;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Detail Transaksi',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                ),
                StatusBadge(label: transaksi.statusLabel, tone: tone),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _BarisRincian(
                label: 'Kode pesanan', nilai: '#${transaksi.orderId}'),
            _BarisRincian(label: 'Metode', nilai: transaksi.metodeLabel),
            _BarisRincian(
              label: 'Tanggal',
              nilai: tanggal == null ? '—' : AppFormatters.tanggal(tanggal),
            ),
            if (transaksi.expiredAt != null)
              _BarisRincian(
                label: 'Berlaku sampai',
                nilai: AppFormatters.tanggal(transaksi.expiredAt!),
              ),
            const Divider(height: AppSpacing.xl),
            for (final item in tagihan)
              _BarisRincian(
                label: item.judul,
                nilai: AppFormatters.rupiah(item.nominal),
              ),
            const SizedBox(height: AppSpacing.xs),
            _BarisRincian(
              label: 'Total pembayaran',
              nilai: AppFormatters.rupiah(transaksi.grossAmount),
              tebal: true,
            ),
            if (onLanjutkan != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Lanjutkan Pembayaran',
                icon: Icons.play_circle_outline_rounded,
                onPressed: onLanjutkan,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BarisRincian extends StatelessWidget {
  const _BarisRincian({
    required this.label,
    required this.nilai,
    this.tebal = false,
  });

  final String label;
  final String nilai;
  final bool tebal;

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontSize: tebal ? 14 : 12.5,
      fontWeight: tebal ? FontWeight.w800 : FontWeight.w400,
      color: tebal ? AppColors.ink : AppColors.textSecondary,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(label, style: gaya)),
          Text(
            nilai,
            style: gaya.copyWith(
              color: tebal ? AppColors.ink : AppColors.inkSoft,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

(StatusTone, String) _status(TagihanItem item) {
  if (item.lunas) {
    return (StatusTone.success, 'Lunas');
  }

  if (item.terlambat) {
    return (StatusTone.danger, 'Terlambat');
  }

  return (StatusTone.warning, 'Belum Dibayar');
}
