import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../state/providers.dart';

enum _GantiEmailStep { requestCode, verifyCode }

/// Alur dua langkah ganti email: minta OTP ke email baru lalu verifikasi.
class GantiEmailPage extends ConsumerStatefulWidget {
  const GantiEmailPage({super.key});

  @override
  ConsumerState<GantiEmailPage> createState() => _GantiEmailPageState();
}

class _GantiEmailPageState extends ConsumerState<GantiEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  _GantiEmailStep _step = _GantiEmailStep.requestCode;
  String _emailBaru = '';
  bool _loading = false;
  int _cooldown = 0;
  Timer? _timer;
  String? _error;
  String? _infoMessage;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  void _clearError(String field) {
    if (!_fieldErrors.containsKey(field) && _error == null) {
      return;
    }

    setState(() {
      _fieldErrors = Map.of(_fieldErrors)..remove(field);
      _error = null;
    });
  }

  String? _validateEmailBaru(String? value) {
    final emailError = Validators.email(value);

    if (emailError != null) {
      return emailError;
    }

    final emailSekarang = ref.read(authControllerProvider).user?.email.trim();

    if (emailSekarang != null &&
        emailSekarang.isNotEmpty &&
        value!.trim().toLowerCase() == emailSekarang.toLowerCase()) {
      return 'Email baru tidak boleh sama dengan email saat ini.';
    }

    return null;
  }

  String? _validateCode(String? value) {
    final trimmed = value?.trim() ?? '';

    if (trimmed.isEmpty) {
      return 'Kode OTP wajib diisi.';
    }

    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      return 'Kode OTP harus 6 digit angka.';
    }

    return null;
  }

  Future<void> _kirimKode({bool kirimUlang = false}) async {
    if (!kirimUlang) {
      final form = _formKey.currentState;

      if (form == null || !form.validate()) {
        return;
      }
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _infoMessage = null;
      _fieldErrors = {};
    });

    final email = kirimUlang ? _emailBaru : _emailController.text.trim();

    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .requestEmailChange(email: email);

      if (!mounted) {
        return;
      }

      _emailBaru = email;
      _startCooldown();
      setState(() {
        _step = _GantiEmailStep.verifyCode;
        _infoMessage = message;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = error.message;
        _fieldErrors = error.fieldErrors.map(
          (key, value) => MapEntry(key, value.first),
        );
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = 'Kode OTP belum dapat dikirim. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _simpanEmail() async {
    final form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      await ref.read(authControllerProvider.notifier).verifyEmailChange(
            email: _emailBaru,
            code: _codeController.text.trim(),
          );

      if (!mounted) {
        return;
      }

      _timer?.cancel();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Email berhasil diperbarui.')),
        );

      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = error.message;
        _fieldErrors = error.fieldErrors.map(
          (key, value) => MapEntry(key, value.first),
        );
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = 'Email belum berhasil diperbarui. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _kembali() {
    if (_step == _GantiEmailStep.verifyCode) {
      setState(() {
        _step = _GantiEmailStep.requestCode;
        _error = null;
        _infoMessage = null;
        _fieldErrors = {};
        _cooldown = 0;
      });
      _timer?.cancel();
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final emailSekarang = user?.email ?? '-';
    final verifikasi = _step == _GantiEmailStep.verifyCode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ganti Email'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: _loading ? null : _kembali,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.coralSoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        Icons.mail_outline_rounded,
                        color: AppColors.coral,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email saat ini',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                    ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            emailSekarang,
                            key: const Key('ganti-email-sekarang'),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _PesanError(
                  message: _error!,
                  onDismiss: () => setState(() => _error = null),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.greenSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border:
                        Border.all(color: AppColors.green.withOpacity(0.25)),
                  ),
                  child: Text(
                    _infoMessage!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                        ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (!verifikasi) ...[
                Text(
                  'Masukkan email baru yang aktif. Kami akan mengirim kode '
                  'verifikasi 6 digit ke email tersebut.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  key: const Key('ganti-email-email'),
                  label: 'Email baru',
                  hint: 'nama@email.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  controller: _emailController,
                  validator: _validateEmailBaru,
                  serverError: _fieldErrors['email'],
                  autofillHints: const [AutofillHints.email],
                  onChanged: (_) => _clearError('email'),
                  onFieldSubmitted: (_) => _kirimKode(),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  key: const Key('ganti-email-kirim'),
                  label: 'Kirim Kode Verifikasi',
                  icon: Icons.send_outlined,
                  loading: _loading,
                  onPressed: () => _kirimKode(),
                ),
              ] else ...[
                Text(
                  'Masukkan kode 6 digit yang dikirim ke $_emailBaru. '
                  'Kode berlaku selama 5 menit.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  key: const Key('ganti-email-kode'),
                  label: 'Kode Verifikasi',
                  hint: '6 digit angka',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  controller: _codeController,
                  validator: _validateCode,
                  serverError: _fieldErrors['code'],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  autofillHints: const [AutofillHints.oneTimeCode],
                  onChanged: (_) => _clearError('code'),
                  onFieldSubmitted: (_) => _simpanEmail(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('ganti-email-kirim-ulang'),
                    onPressed: (_loading || _cooldown > 0)
                        ? null
                        : () => _kirimKode(kirimUlang: true),
                    child: Text(
                      _cooldown > 0
                          ? 'Kirim ulang kode (${_cooldown}d)'
                          : 'Kirim ulang kode',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  key: const Key('ganti-email-simpan'),
                  label: 'Simpan Email Baru',
                  icon: Icons.check_rounded,
                  loading: _loading,
                  onPressed: _simpanEmail,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PesanError extends StatelessWidget {
  const _PesanError({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.red.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.red),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                  ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            tooltip: 'Tutup',
          ),
        ],
      ),
    );
  }
}
