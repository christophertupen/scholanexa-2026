import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error_dialog.dart';

/// Tombol unduh/buka lampiran dengan indikator loading dan pesan hasil.
class UnduhLampiranButton extends ConsumerStatefulWidget {
  const UnduhLampiranButton({
    super.key,
    required this.path,
    this.label = 'Buka',
    this.iconOnly = false,
  });

  final String path;
  final String label;
  final bool iconOnly;

  @override
  ConsumerState<UnduhLampiranButton> createState() =>
      _UnduhLampiranButtonState();
}

class _UnduhLampiranButtonState extends ConsumerState<UnduhLampiranButton> {
  bool _mengunduh = false;

  Future<void> _unduh() async {
    if (_mengunduh) {
      return;
    }

    setState(() => _mengunduh = true);

    try {
      await ref.read(pengunduhBerkasProvider).unduhDanBuka(widget.path);

      if (!mounted) {
        return;
      }

      _pesan('Berkas berhasil diunduh.', sukses: true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      _pesan(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      _pesan('Berkas belum berhasil diunduh. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _mengunduh = false);
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Unduhan Gagal', message: teks);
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
    const indicator = SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: AppColors.coral,
      ),
    );

    if (widget.iconOnly) {
      return IconButton(
        key: const Key('unduh-lampiran'),
        onPressed: _mengunduh ? null : _unduh,
        tooltip: widget.label,
        icon: _mengunduh
            ? indicator
            : const Icon(
                Icons.download_rounded,
                size: 20,
                color: AppColors.coralDark,
              ),
      );
    }

    return TextButton.icon(
      key: const Key('unduh-lampiran'),
      onPressed: _mengunduh ? null : _unduh,
      icon: _mengunduh
          ? indicator
          : const Icon(
              Icons.download_rounded,
              size: 18,
              color: AppColors.coralDark,
            ),
      label: Text(
        widget.label,
        style: const TextStyle(
          color: AppColors.coralDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
