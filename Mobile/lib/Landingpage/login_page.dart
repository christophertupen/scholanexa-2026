import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/validators.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_text_field.dart';
import 'state/providers.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/scholanexa_logo.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      final message = ref.read(authControllerProvider).errorMessage;

      if (message != null) {
        setState(() => _error = message);
        ref.read(authControllerProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _needsVerification =>
      _error != null &&
      _error!.toLowerCase().contains('verifikasi') &&
      _emailController.text.trim().isNotEmpty;

  void _clearError(String field) {
    if (!_fieldErrors.containsKey(field) && _error == null) {
      return;
    }

    setState(() {
      _fieldErrors = Map.of(_fieldErrors)..remove(field);
      _error = null;
    });
  }

  Future<void> _submit() async {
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
      await ref.read(authControllerProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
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
        _error = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _openOtpVerification() {
    final location = Uri(
      path: '/otp',
      queryParameters: {'email': _emailController.text.trim()},
    ).toString();

    context.push(location);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Masuk ke Akun',
      subtitle: 'Silakan masukkan email dan kata sandi akun Anda.',
      showBack: false,
      centerHeader: true,
      topSpacing: AppSpacing.xxl,
      header: const ScholaNexaLogo(size: 92),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Belum punya akun?',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
          ),
          TextButton(
            key: const Key('login-register'),
            onPressed: () => context.push('/register'),
            child: const Text('Daftar sekarang'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              AuthErrorBanner(
                message: _error!,
                actionLabel: _needsVerification ? 'Verifikasi email' : null,
                onAction: _needsVerification ? _openOtpVerification : null,
                onDismiss: () => setState(() => _error = null),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppTextField(
              key: const Key('login-email'),
              label: 'Email',
              hint: 'nama@email.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              controller: _emailController,
              validator: Validators.email,
              serverError: _fieldErrors['email'],
              autofillHints: const [AutofillHints.email],
              onChanged: (_) => _clearError('email'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('login-password'),
              label: 'Kata Sandi',
              hint: 'Masukkan kata sandi',
              obscureText: true,
              textInputAction: TextInputAction.done,
              controller: _passwordController,
              validator: Validators.password,
              serverError: _fieldErrors['password'],
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => _clearError('password'),
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push('/forgot-password'),
                child: const Text('Lupa Kata Sandi?'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: const Key('login-submit'),
              label: 'Masuk',
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
