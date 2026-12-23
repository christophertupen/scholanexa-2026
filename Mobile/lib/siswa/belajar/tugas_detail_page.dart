import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/files/berkas_picker.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';
import '../models/tugas_item.dart';
import '../state/belajar_providers.dart';
import '../state/ringkasan_providers.dart';
import '../widgets/mapel_visual.dart';
import 'detail_header.dart';
import 'tugas_tampilan.dart';

/// Detail tugas: instruksi, lampiran, unggah jawaban, dan hasil penilaian.
class TugasDetailPage extends ConsumerStatefulWidget {
  const TugasDetailPage({super.key, required this.tugas});

  final TugasItem tugas;

  @override
  ConsumerState<TugasDetailPage> createState() => _TugasDetailPageState();
}

class _TugasDetailPageState extends ConsumerState<TugasDetailPage> {
  late PengumpulanItem? _pengumpulan;
  BerkasTerpilih? _berkas;
  bool _mengirim = false;

  TugasItem get _tugas => widget.tugas;

  StatusTugas get _status => statusTugas(
        pengumpulan: _pengumpulan,
        deadline: _tugas.deadline,
      );

  bool get _dinilai => _pengumpulan?.dinilai ?? false;

  bool get _terkunci =>
      _pengumpulan == null && _status == StatusTugas.terlambat;

  @override
  void initState() {
    super.initState();
    _pengumpulan = _tugas.pengumpulan;
  }

  Future<void> _pilihBerkas() async {
    try {
      final berkas = await ref.read(pemilihBerkasProvider).pilih();

      if (berkas == null || !mounted) {
        return;
      }

      final masalah = periksaBerkas(berkas);

      if (masalah != null) {
        _pesan(masalah);
        return;
      }

      setState(() => _berkas = berkas);
    } catch (_) {
      if (mounted) {
        _pesan('Berkas tidak dapat dibuka. Coba pilih berkas lain.');
      }
    }
  }

  Future<void> _kirim() async {
    final berkas = _berkas;

    if (berkas == null) {
      return;
    }

    final masalah = periksaBerkas(berkas);

    if (masalah != null) {
      _pesan(masalah);
      return;
    }

    setState(() => _mengirim = true);

    try {
      final repository = ref.read(belajarRepositoryProvider);
      final pengumpulan = _pengumpulan;
      late final PengumpulanItem hasil;

      if (pengumpulan == null) {
        hasil = await repository.kumpulkan(
          tugasId: _tugas.id,
          siswaId: await _idSiswa(),
          berkas: berkas,
        );
      } else {
        hasil = await repository.gantiBerkas(
          pengumpulanId: pengumpulan.id,
          berkas: berkas,
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _pengumpulan = hasil;
        _berkas = null;
        _mengirim = false;
      });

      ref.invalidate(tugasListProvider);
      ref.invalidate(ringkasanTugasProvider);
      _pesan('Tugas berhasil dikumpulkan.', sukses: true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _mengirim = false);
      _pesan(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() => _mengirim = false);
      _pesan('Tugas belum berhasil dikumpulkan. Coba lagi.');
    }
  }

  Future<int> _idSiswa() async {
    final user = ref.read(authControllerProvider).user;
    final id = user?.profil?.siswaId;

    if (id != null) {
      return id;
    }

    final lengkap = await ref.read(authRepositoryProvider).me();
    final fallback = lengkap.profil?.siswaId;

    if (fallback == null) {
      throw const ApiException(message: 'Profil siswa tidak ditemukan.');
    }

    return fallback;
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Pengumpulan Gagal', message: teks);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: AppColors.green,
        ),
      );
  }

  Future<void> _bukaBantuan() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cara Mengumpulkan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Periksa instruksi dan tenggat sebelum mengumpulkan. '
                  'Format berkas yang didukung: PDF, dokumen Office, gambar, '
                  'atau arsip dengan ukuran maksimal 20 MB. Setelah tugas '
                  'dinilai, jawaban tidak dapat diganti.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.55,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visual = mapelVisual(_tugas.mataPelajaran);
    final keterangan = _tugas.guru.isEmpty
        ? _tugas.mataPelajaran
        : '${_tugas.mataPelajaran} • ${_tugas.guru}';
    final tenggat = _tugas.deadline?.toLocal();
    final deskripsi = _tugas.deskripsi;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          key: const Key('tugas-detail-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            DetailHeader(
              backKey: const Key('tugas-detail-back'),
              helpKey: const Key('tugas-detail-help'),
              onBack: () => Navigator.of(context).pop(),
              onHelp: _bukaBantuan,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: visual.$3,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(visual.$1, size: 24, color: visual.$2),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _tugas.judul,
                    key: const Key('tugas-detail-title'),
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                badgeStatusTugas(_status),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(keterangan, style: textTheme.bodyMedium),
            if (tenggat != null) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: DetailBadgeInfo(
                  text: 'Tenggat: ${labelTenggatPenuh(tenggat)}',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            const Divider(color: AppColors.border),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Instruksi Tugas',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              deskripsi?.trim().isNotEmpty == true
                  ? deskripsi!
                  : 'Guru belum menambahkan instruksi tambahan. '
                      'Kerjakan tugas sesuai arahan di kelas.',
              style: textTheme.bodyMedium?.copyWith(
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
            if (_tugas.fileName != null && _tugas.fileName!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _KartuLampiran(
                fileName: _tugas.fileName!,
                filePath: _tugas.filePath,
              ),
            ],
            if (_dinilai) ...[
              const SizedBox(height: AppSpacing.xl),
              _KartuNilai(pengumpulan: _pengumpulan!),
              if (_pengumpulan!.catatanGuru?.trim().isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.md),
                _KartuCatatan(pengumpulan: _pengumpulan!),
              ],
            ] else ...[
              const SizedBox(height: AppSpacing.xl),
              _BagianUnggah(
                pengumpulan: _pengumpulan,
                berkas: _berkas,
                terkunci: _terkunci,
                onPilih: _pilihBerkas,
                onHapusBerkas: () => setState(() => _berkas = null),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _barAksi(),
    );
  }

  Widget? _barAksi() {
    if (_dinilai) {
      return null;
    }

    if (_terkunci) {
      return const _BarBawah(
        child: AppButton(
          label: 'Kumpulkan Tugas',
          trailingIcon: Icons.send_outlined,
          onPressed: null,
        ),
      );
    }

    if (_pengumpulan == null) {
      return _BarBawah(
        child: AppButton(
          key: const Key('tugas-kumpulkan'),
          label: 'Kumpulkan Tugas',
          trailingIcon: Icons.send_outlined,
          loading: _mengirim,
          onPressed: _berkas == null ? null : _kirim,
        ),
      );
    }

    if (_berkas == null) {
      return _BarBawah(
        child: AppButton(
          key: const Key('tugas-ganti-berkas'),
          label: 'Ganti File',
          icon: Icons.cached_rounded,
          variant: AppButtonVariant.secondary,
          onPressed: _mengirim ? null : _pilihBerkas,
        ),
      );
    }

    return _BarBawah(
      child: Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Batal',
              variant: AppButtonVariant.secondary,
              onPressed:
                  _mengirim ? null : () => setState(() => _berkas = null),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: AppButton(
              key: const Key('tugas-simpan'),
              label: 'Simpan',
              loading: _mengirim,
              onPressed: _kirim,
            ),
          ),
        ],
      ),
    );
  }
}

class _BagianUnggah extends StatelessWidget {
  const _BagianUnggah({
    required this.pengumpulan,
    required this.berkas,
    required this.terkunci,
    required this.onPilih,
    required this.onHapusBerkas,
  });

  final PengumpulanItem? pengumpulan;
  final BerkasTerpilih? berkas;
  final bool terkunci;
  final VoidCallback onPilih;
  final VoidCallback onHapusBerkas;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Unggah Berkas Tugas',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              'Maks. 20 MB',
              style: textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        const _InfoBerkas(),
        const SizedBox(height: AppSpacing.md),
        if (pengumpulan == null)
          if (terkunci)
            const _KotakTerkunci()
          else if (berkas == null)
            _KotakPilihBerkas(onTap: onPilih)
          else
            _KartuBerkasBaru(
              berkas: berkas!,
              onHapus: onHapusBerkas,
            )
        else if (berkas != null)
          _KartuBerkasBaru(
            berkas: berkas!,
            onHapus: onHapusBerkas,
          )
        else
          _KartuJawaban(pengumpulan: pengumpulan!),
      ],
    );
  }
}

class _InfoBerkas extends StatelessWidget {
  const _InfoBerkas();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.textTertiary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Format yang didukung: PDF, dokumen Office, gambar, atau '
              'arsip. Maksimal 20 MB.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakPilihBerkas extends StatelessWidget {
  const _KotakPilihBerkas({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        key: const Key('tugas-pilih-berkas'),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: CustomPaint(
          painter: _GarisPutusPainter(),
          child: SizedBox(
            height: 156,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    size: 24,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  'Pilih Berkas atau Tarik ke Sini',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'PDF, DOCX, JPG, PNG, atau ZIP',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KotakTerkunci extends StatelessWidget {
  const _KotakTerkunci();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GarisPutusPainter(),
      child: SizedBox(
        height: 156,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 22,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                'Pengumpulan ditutup karena melewati batas waktu',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Batas pengumpulan tugas telah berakhir.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textTertiary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuJawaban extends StatelessWidget {
  const _KartuJawaban({required this.pengumpulan});

  final PengumpulanItem pengumpulan;

  @override
  Widget build(BuildContext context) {
    final waktu = pengumpulan.waktuKumpul?.toLocal();
    final keterangan = waktu == null
        ? 'Dikumpulkan'
        : 'Dikumpulkan ${AppFormatters.tanggalPendek(waktu)}, '
            '${AppFormatters.jamTitik(waktu)}';
    final terlambat = pengumpulan.status == 'terlambat';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      border: Border.all(
        color: terlambat ? AppColors.red.withOpacity(0.25) : AppColors.border,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: terlambat ? AppColors.redSoft : AppColors.coralSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              Icons.description_outlined,
              size: 22,
              color: terlambat ? AppColors.red : AppColors.coralDark,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pengumpulan.fileName ?? 'Berkas jawaban',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  keterangan,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (pengumpulan.fileJawaban?.isNotEmpty == true)
            UnduhLampiranButton(
              path: pengumpulan.fileJawaban!,
              iconOnly: true,
            ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: terlambat ? AppColors.redSoft : AppColors.greenSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              terlambat ? Icons.error_outline_rounded : Icons.check_rounded,
              size: 18,
              color: terlambat ? AppColors.red : AppColors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuBerkasBaru extends StatelessWidget {
  const _KartuBerkasBaru({required this.berkas, required this.onHapus});

  final BerkasTerpilih berkas;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('tugas-berkas-baru'),
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      border: Border.all(color: AppColors.coral.withOpacity(0.35)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.coralSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.description_outlined,
              size: 22,
              color: AppColors.coralDark,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  berkas.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${AppFormatters.ukuranBerkas(berkas.ukuran)} • Siap diunggah',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('tugas-hapus-berkas'),
            onPressed: onHapus,
            icon: const Icon(Icons.close_rounded, size: 20),
            color: AppColors.textTertiary,
            tooltip: 'Hapus berkas',
          ),
        ],
      ),
    );
  }
}

class _KartuLampiran extends StatelessWidget {
  const _KartuLampiran({required this.fileName, this.filePath});

  final String fileName;
  final String? filePath;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.insert_drive_file_outlined,
              size: 22,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Lampiran dari guru',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          if (filePath?.isNotEmpty == true)
            UnduhLampiranButton(path: filePath!),
        ],
      ),
    );
  }
}

class _KartuNilai extends StatelessWidget {
  const _KartuNilai({required this.pengumpulan});

  final PengumpulanItem pengumpulan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nilai = pengumpulan.nilai;
    final predikat = pengumpulan.predikat;
    final tone = switch (predikat) {
      'A' => StatusTone.success,
      'B' => StatusTone.info,
      'C' => StatusTone.warning,
      _ => StatusTone.danger,
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.blueSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_outline_rounded,
                  size: 20,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  'NILAI KAMU',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              StatusBadge(label: predikat, tone: tone),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppFormatters.angka(nilai ?? 0),
                style: textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                '/100',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KartuCatatan extends StatelessWidget {
  const _KartuCatatan({required this.pengumpulan});

  final PengumpulanItem pengumpulan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  'Catatan Guru',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (pengumpulan.dinilaiOleh != null)
                Flexible(
                  child: Text(
                    pengumpulan.dinilaiOleh!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              pengumpulan.catatanGuru!,
              style: textTheme.bodySmall?.copyWith(height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarBawah extends StatelessWidget {
  const _BarBawah({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GarisPutusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.lg)),
      );

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;

      while (distance < metric.length) {
        final next = math.min(distance + 6, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
