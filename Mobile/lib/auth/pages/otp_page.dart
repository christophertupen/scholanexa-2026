import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../state/providers.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/otp_input.dart';
import '../widgets/otp_keypad.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({
    super.key,
    required this.email,
    this.emailSent = true,
  });

  final String? email;
  final bool emailSent;

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  static const int _resendSeconds = 60;

  String _code = '';
  int _secondsLeft = _resendSeconds;
  Timer? _timer;

  bool _loading = false;
  bool _resending = false;
  bool _codeError = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _resetCountdown() {
    setState(() => _secondsLeft = _resendSeconds);
    _startTimer();
  }

  void _appendDigit(String digit) {
    if (_code.length >= OtpInput.length || _loading) {
      return;
    }

    setState(() {
      _code += digit;
      _codeError = false;
      _error = null;
    });
  }

  void _backspace() {
    if (_code.isEmpty || _loading) {
      return;
    }

    setState(() {
      _code = _code.substring(0, _code.length - 1);
      _codeError = false;
      _error = null;
    });
  }

  Future<void> _verify() async {
    final email = widget.email;

    if (email == null || email.isEmpty) {
      setState(() => _error = 'Email tidak ditemukan. Ulangi pendaftaran.');
      return;
    }

    if (_code.length != OtpInput.length) {
      setState(() {
        _error = 'Masukkan 6 digit kode OTP.';
        _codeError = true;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _codeError = false;
    });

    try {
      await ref.read(authControllerProvider.notifier).verifyOtp(
            email: email,
            code: _code,
          );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = error.message;
        _codeError = error.fieldErrors.containsKey('code');
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = 'Verifikasi gagal. Periksa koneksi lalu coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _resend() async {
    final email = widget.email;

    if (email == null || email.isEmpty || _secondsLeft > 0 || _resending) {
      return;
    }

    setState(() {
      _resending = true;
      _error = null;
    });

    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .resendOtp(email: email);

      if (!mounted) {
        return;
      }

      _resetCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() => _error = 'Gagal mengirim ulang kode. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.email;

    if (email == null || email.isEmpty) {
      return AuthScaffold(
        title: 'Verifikasi email',
        subtitle: 'Data verifikasi tidak lengkap.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthErrorBanner(
              message:
                  'Email tidak ditemukan. Silakan kembali ke halaman pendaftaran.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Kembali ke pendaftaran',
              onPressed: () => context.go('/register'),
            ),
          ],
        ),
      );
    }

    return AuthScaffold(
      title: 'Masukkan Kode Verifikasi',
      subtitle: 'Kode verifikasi 6 digit telah dikirimkan ke email $email. '
          'Kode berlaku 5 menit.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.emailSent) ...[
            const _WarningBanner(
              message:
                  'Email verifikasi gagal dikirim. Gunakan tombol kirim ulang di bawah.',
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_error != null) ...[
            AuthErrorBanner(
              message: _error!,
              onDismiss: () => setState(() => _error = null),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          OtpInput(code: _code, hasError: _codeError),
          const SizedBox(height: AppSpacing.lg),
          Center(child: _buildResend()),
          const SizedBox(height: AppSpacing.xxl),
          OtpKeypad(
            onDigit: _appendDigit,
            onBackspace: _backspace,
            enabled: !_loading,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            key: const Key('otp-submit'),
            label: 'Verifikasi & Lanjutkan',
            loading: _loading,
            onPressed: _code.length == OtpInput.length ? _verify : null,
          ),
        ],
      ),
    );
  }

  Widget _buildResend() {
    if (_secondsLeft > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text.rich(
              TextSpan(
                text: 'Kirim ulang kode dalam ',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: _formatSeconds(_secondsLeft),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return TextButton(
      key: const Key('otp-resend'),
      onPressed: _resending ? null : _resend,
      child: Text(_resending ? 'Mengirim…' : 'Kirim ulang kode'),
    );
  }

  String _formatSeconds(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.amber.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.mark_email_unread_outlined,
            size: 18,
            color: AppColors.amber,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: AppColors.amber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
