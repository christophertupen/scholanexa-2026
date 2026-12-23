import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Apakah URL sudah mencapai halaman selesai pembayaran.
///
/// Bila `finishRedirectUrl` dikonfigurasi backend, host dan path harus sama
/// persis. Dengan begitu situs lain tidak bisa memalsukan "pembayaran selesai"
/// hanya dengan memakai path yang mirip.
bool halamanPembayaranSelesai(String url, String finishRedirectUrl) {
  final uri = Uri.tryParse(url);

  if (uri == null) {
    return false;
  }

  if (uri.scheme == 'scholanexa') {
    return true;
  }

  final target = Uri.tryParse(finishRedirectUrl);

  if (target != null && target.host.isNotEmpty) {
    return uri.host == target.host && uri.path == target.path;
  }

  return uri.path.contains('/pembayaran/selesai');
}

/// Skema URL yang aman dimuat langsung di WebView pembayaran.
///
/// Skema aplikasi lain (`intent://`, `gojek://`, `bca://`, ...) diblokir agar
/// halaman pembayaran tidak bisa memicu aplikasi eksternal sembarangan.
bool skemaPembayaranAman(String skema) {
  return skema == 'http' ||
      skema == 'https' ||
      skema == 'about' ||
      skema == 'data' ||
      skema == 'blob';
}

/// Abstraksi pembuka halaman pembayaran agar mudah diganti pada widget test.
abstract interface class PembayaranLauncher {
  Future<bool> buka(
    BuildContext context, {
    required String url,
    required String orderId,
    String? finishRedirectUrl,
    bool sandbox = false,
  });
}

/// Membuka halaman Midtrans Snap di dalam aplikasi.
class WebViewPembayaranLauncher implements PembayaranLauncher {
  const WebViewPembayaranLauncher();

  @override
  Future<bool> buka(
    BuildContext context, {
    required String url,
    required String orderId,
    String? finishRedirectUrl,
    bool sandbox = false,
  }) async {
    if (url.isEmpty) {
      return false;
    }

    final hasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PembayaranMidtransPage(
          url: url,
          orderId: orderId,
          finishRedirectUrl: finishRedirectUrl,
          sandbox: sandbox,
        ),
      ),
    );

    return hasil ?? false;
  }
}

final pembayaranLauncherProvider = Provider<PembayaranLauncher>((ref) {
  return const WebViewPembayaranLauncher();
});

/// WebView Midtrans Snap dengan indikator muat dan tombol tutup.
class PembayaranMidtransPage extends StatefulWidget {
  const PembayaranMidtransPage({
    super.key,
    required this.url,
    required this.orderId,
    this.finishRedirectUrl,
    this.sandbox = false,
  });

  final String url;
  final String orderId;
  final String? finishRedirectUrl;
  final bool sandbox;

  @override
  State<PembayaranMidtransPage> createState() => _PembayaranMidtransPageState();
}

class _PembayaranMidtransPageState extends State<PembayaranMidtransPage> {
  late final WebViewController _controller;
  double _progres = 0;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progres) {
            if (mounted) {
              setState(() => _progres = progres / 100);
            }
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _memuat = true;
                _galat = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _memuat = false);
            }
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame == false) {
              return;
            }

            setState(() {
              _memuat = false;
              _galat = 'Halaman pembayaran tidak dapat dimuat. '
                  'Periksa koneksi internet lalu coba lagi.';
            });
          },
          onNavigationRequest: (request) {
            if (_halamanSelesai(request.url)) {
              Navigator.of(context).pop(true);

              return NavigationDecision.prevent;
            }

            final uri = Uri.tryParse(request.url);

            if (uri == null || !skemaPembayaranAman(uri.scheme)) {
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  bool _halamanSelesai(String url) {
    return halamanPembayaranSelesai(url, widget.finishRedirectUrl ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pembayaran'),
            if (widget.sandbox) ...[
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  'SANDBOX',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: AppColors.amberDeep,
                  ),
                ),
              ),
            ],
          ],
        ),
        leading: IconButton(
          tooltip: 'Tutup pembayaran',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: _progres,
            minHeight: 3,
            backgroundColor: AppColors.surfaceMuted,
            color: AppColors.coral,
            semanticsLabel: 'Memuat pembayaran',
          ),
        ),
      ),
      body: _galat == null
          ? Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_memuat)
                  const Positioned(
                    top: AppSpacing.sm,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    ),
                  ),
              ],
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 40,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _galat!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _galat = null;
                          _memuat = true;
                        });
                        _controller.reload();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
