import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/app_text_field.dart';
import '../state/providers.dart';
import '../widgets/auth_scaffold.dart';

enum _ResetStep { requestCode, newPassword }

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _requestFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  _ResetStep _step = _ResetStep.requestCode;
  bool _loading = false;
  int _cooldown = 0;
  Timer? _timer;
  String? _infoMessage;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasLetter => RegExp(r'[A-Za-z]').hasMatch(_passwordController.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordController.text);
  bool get _hasSymbol =>
      RegExp(r'[^A-Za-z0-9\s]').hasMatch(_passwordController.text);

  bool get _passwordMeetsRules =>
      _hasMinLength && _hasLetter && _hasNumber && _hasSymbol;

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

  void _tampilkanError(String message, {String title = 'Terjadi Kesalahan'}) {
    if (!mounted) {
      return;
    }

    showAppErrorDialog(context, title: title, message: message);
  }

  void _clearError(String field) {
    if (!_fieldErrors.containsKey(field)) {
      return;
    }

    setState(() {
      _fieldErrors = Map.of(_fieldErrors)..remove(field);
    });
  }

  Future<void> _sendResetCode({bool isResend = false}) async {
    if (!isResend) {
      final form = _requestFormKey.currentState;
      if (form == null || !form.validate()) {
        return;
      }
    } else if (Validators.email(_emailController.text) != null) {
      _tampilkanError(
        'Masukkan email yang valid terlebih dahulu.',
        title: 'Email Tidak Valid',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _infoMessage = null;
      _fieldErrors = {};
    });

    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .requestPasswordReset(email: _emailController.text.trim());

      if (!mounted) {
        return;
      }

      _startCooldown();
      setState(() {
        _step = _ResetStep.newPassword;
        _infoMessage = message;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _fieldErrors = error.fieldErrors.map(
          (key, value) => MapEntry(key, value.first),
        );
      });
      _tampilkanError(error.message, title: 'Gagal Mengirim Kode');
    } catch (_) {
      if (!mounted) {
        return;
      }

      _tampilkanError(
        'Gagal mengirim kode reset. Silakan coba lagi.',
        title: 'Gagal Mengirim Kode',
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _submitNewPassword() async {
    final form = _resetFormKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _infoMessage = null;
      _fieldErrors = {};
    });

    try {
      final message =
          await ref.read(authControllerProvider.notifier).resetPassword(
                email: _emailController.text.trim(),
                code: _codeController.text.trim(),
                password: _passwordController.text,
                passwordConfirmation: _confirmController.text,
              );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

      context.go('/login');
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _fieldErrors = error.fieldErrors.map(
          (key, value) => MapEntry(key, value.first),
        );
      });
      _tampilkanError(error.message, title: 'Gagal Menyimpan Kata Sandi');
    } catch (_) {
      if (!mounted) {
        return;
      }

      _tampilkanError(
        'Gagal menyimpan kata sandi baru. Silakan coba lagi.',
        title: 'Gagal Menyimpan Kata Sandi',
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String? _validateCode(String? value) {
    final trimmed = value?.trim() ?? '';

    if (trimmed.isEmpty) {
      return 'Kode verifikasi wajib diisi.';
    }

    if (!RegExp(r'^\d{4}$').hasMatch(trimmed)) {
      return 'Kode verifikasi harus 4 digit angka.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNewPasswordStep = _step == _ResetStep.newPassword;

    return AuthScaffold(
      title: isNewPasswordStep ? 'Atur Kata Sandi Baru' : 'Lupa Kata Sandi?',
      subtitle: isNewPasswordStep
          ? 'Masukkan kata sandi baru untuk akun ScholaNexa Anda. '
              'Pastikan kata sandi aman dan mudah diingat.'
          : 'Masukkan email yang terdaftar untuk menerima kode verifikasi '
              'pengaturan ulang kata sandi.',
      onBack: isNewPasswordStep
          ? () => setState(() {
                _step = _ResetStep.requestCode;
                _infoMessage = null;
                _fieldErrors = {};
              })
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_infoMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.green.withOpacity(0.25)),
              ),
              child: Text(
                _infoMessage!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
                    ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (!isNewPasswordStep)
            Form(
              key: _requestFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: const Key('forgot-email'),
                    label: 'Email',
                    hint: 'nama@email.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    controller: _emailController,
                    validator: Validators.email,
                    serverError: _fieldErrors['email'],
                    autofillHints: const [AutofillHints.email],
                    onChanged: (_) => _clearError('email'),
                    onFieldSubmitted: (_) => _sendResetCode(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    key: const Key('forgot-send-code'),
                    label: 'Kirim Kode Reset',
                    loading: _loading,
                    onPressed: () => _sendResetCode(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    key: const Key('forgot-already-has-code'),
                    onPressed: _loading
                        ? null
                        : () {
                            if (Validators.email(_emailController.text) !=
                                null) {
                              _requestFormKey.currentState?.validate();
                              return;
                            }
                            setState(() {
                              _step = _ResetStep.newPassword;
                            });
                          },
                    child: const Text('Sudah punya kode? Atur kata sandi baru'),
                  ),
                ],
              ),
            )
          else
            Form(
              key: _resetFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: const Key('reset-code'),
                    label: 'Kode Verifikasi',
                    hint: 'Masukkan kode dari email',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    controller: _codeController,
                    validator: _validateCode,
                    serverError: _fieldErrors['code'],
                    onChanged: (_) => _clearError('code'),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: (_loading || _cooldown > 0)
                          ? null
                          : () => _sendResetCode(isResend: true),
                      child: Text(
                        _cooldown > 0
                            ? 'Kirim ulang kode (${_cooldown}d)'
                            : 'Kirim ulang kode',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextField(
                    key: const Key('reset-password'),
                    label: 'Kata Sandi Baru',
                    hint: 'Minimal 8 karakter',
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    controller: _passwordController,
                    validator: Validators.password,
                    serverError: _fieldErrors['password'],
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: (_) {
                      _clearError('password');
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    key: const Key('reset-password-confirm'),
                    label: 'Konfirmasi Kata Sandi',
                    hint: 'Ulangi kata sandi baru',
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    controller: _confirmController,
                    validator: (value) => Validators.passwordConfirmation(
                      value,
                      _passwordController.text,
                    ),
                    serverError: _fieldErrors['password_confirmation'],
                    onChanged: (_) => _clearError('password_confirmation'),
                    onFieldSubmitted: (_) => _submitNewPassword(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SecurityRuleCard(fulfilled: _passwordMeetsRules),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    key: const Key('reset-submit'),
                    label: 'Simpan Kata Sandi',
                    loading: _loading,
                    onPressed: _submitNewPassword,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SecurityRuleCard extends StatelessWidget {
  const _SecurityRuleCard({required this.fulfilled});

  final bool fulfilled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color:
              fulfilled ? AppColors.green.withOpacity(0.35) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: fulfilled ? AppColors.greenSoft : AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(
              fulfilled ? Icons.check_rounded : Icons.shield_outlined,
              size: 18,
              color: fulfilled ? AppColors.green : AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fulfilled
                      ? 'Syarat Keamanan Terpenuhi'
                      : 'Syarat Keamanan Kata Sandi',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kombinasi minimal 8 huruf, angka & simbol unik',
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
