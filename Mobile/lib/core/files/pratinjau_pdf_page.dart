import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';

import '../../auth/state/providers.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_error_dialog.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';

typedef PembuatPratinjauPdf = Widget Function(
  BuildContext context,
  Uint8List bytes,
);

/// Pratinjau PDF di dalam aplikasi untuk lampiran bank soal.
///
/// Berkas diunduh sebagai byte, lalu dirender dengan `pdfx`. Pada platform
/// yang tidak mendukung renderer PDF, pengguna tetap dapat membuka berkas
/// melalui aplikasi PDF bawaan perangkat.
class PratinjauPdfPage extends ConsumerStatefulWidget {
  const PratinjauPdfPage({
    super.key,
    required this.path,
    required this.judul,
    this.namaBerkas,
    this.pembuatPratinjau,
  });

  final String path;
  final String judul;
  final String? namaBerkas;
  final PembuatPratinjauPdf? pembuatPratinjau;

  @override
  ConsumerState<PratinjauPdfPage> createState() => _PratinjauPdfPageState();
}

class _PratinjauPdfPageState extends ConsumerState<PratinjauPdfPage> {
  BerkasUnduhan? _berkas;
  String? _pesanGalat;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _pesanGalat = null;
    });

    try {
      final berkas = await ref.read(pengambilBerkasProvider).ambil(widget.path);

      if (!mounted) {
        return;
      }

      setState(() => _berkas = berkas);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _pesanGalat = error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(
        () => _pesanGalat = 'Berkas PDF belum berhasil dimuat. Coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _memuat = false);
      }
    }
  }

  Future<void> _bukaEksternal() async {
    try {
      await ref.read(pengunduhBerkasProvider).unduhDanBuka(widget.path);

      if (mounted) {
        _pesan('Berkas dibuka dengan aplikasi PDF perangkat.', sukses: true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _pesan(error.message);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Berkas belum berhasil dibuka. Coba lagi.');
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Berkas Gagal Dibuka', message: teks);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (widget.namaBerkas != null &&
                widget.namaBerkas!.trim().isNotEmpty)
              Text(
                widget.namaBerkas!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        actions: [
          UnduhLampiranButton(
            path: widget.path,
            label: 'Unduh PDF',
            iconOnly: true,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: _isi(context),
    );
  }

  Widget _isi(BuildContext context) {
    if (_memuat) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.blue),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Menyiapkan pratinjau PDF...',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    final galat = _pesanGalat;

    if (galat != null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          const SizedBox(height: AppSpacing.xxl),
          AppCard(
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: AppColors.redSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 28,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'PDF belum dapat ditampilkan',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  galat,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Coba lagi',
                  icon: Icons.refresh_rounded,
                  onPressed: _muat,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: _bukaEksternal,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Buka dengan aplikasi PDF'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final berkas = _berkas;

    if (berkas == null) {
      return const SizedBox.shrink();
    }

    final pembuat = widget.pembuatPratinjau;

    if (pembuat != null) {
      return pembuat(context, berkas.bytes);
    }

    if (!_didukungPratinjau) {
      return _KartuTidakDidukung(onBuka: _bukaEksternal);
    }

    return _PratinjauPdfViewer(bytes: berkas.bytes);
  }

  bool get _didukungPratinjau {
    if (kIsWeb) {
      return true;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows =>
        true,
      _ => false,
    };
  }
}

class _KartuTidakDidukung extends StatelessWidget {
  const _KartuTidakDidukung({required this.onBuka});

  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        const SizedBox(height: AppSpacing.xxl),
        AppCard(
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: AppColors.blueSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 28,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Pratinjau belum didukung',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Perangkat ini belum memiliki renderer PDF bawaan aplikasi. '
                'Berkas tetap dapat dibuka dengan aplikasi PDF perangkat.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Buka dengan aplikasi PDF',
                icon: Icons.open_in_new_rounded,
                onPressed: onBuka,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PratinjauPdfViewer extends StatefulWidget {
  const _PratinjauPdfViewer({required this.bytes});

  final Uint8List bytes;

  @override
  State<_PratinjauPdfViewer> createState() => _PratinjauPdfViewerState();
}

class _PratinjauPdfViewerState extends State<_PratinjauPdfViewer> {
  late final PdfControllerPinch _controller = PdfControllerPinch(
    document: PdfDocument.openData(widget.bytes),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PdfViewPinch(
      controller: _controller,
      backgroundDecoration: const BoxDecoration(color: AppColors.surfaceMuted),
      builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        pageLoaderBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
      ),
    );
  }
}
