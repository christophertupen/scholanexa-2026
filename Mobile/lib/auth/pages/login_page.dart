import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../shared/models/user_profile.dart';
import '../state/providers.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/scholanexa_logo.dart';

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
  bool _googleLoading = false;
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

  bool _needsGoogleRoleOrNis(ApiException error) {
    if (error.fieldErrors.containsKey('nis') ||
        error.fieldErrors.containsKey('role')) {
      return true;
    }

    final lower = error.message.toLowerCase();

    return error.statusCode == 404 ||
        lower.contains('nis') ||
        lower.contains('belum terdaftar');
  }

  Future<void> _submitGoogle() async {
    if (_loading || _googleLoading) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _googleLoading = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      final credential = await ref.read(googleAuthClientProvider).signIn();

      if (credential == null || !mounted) {
        return;
      }

      try {
        await ref
            .read(authControllerProvider.notifier)
            .loginWithGoogle(idToken: credential.idToken);
      } on ApiException catch (error) {
        if (!mounted) {
          return;
        }

        if (!_needsGoogleRoleOrNis(error)) {
          setState(() => _error = error.message);
          return;
        }

        final extra = await showModalBottomSheet<({UserRole role, String nis})>(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          builder: (context) => _GoogleRoleNisSheet(
            email: credential.email,
            initialError: error.message,
          ),
        );

        if (extra == null || !mounted) {
          return;
        }

        await ref.read(authControllerProvider.notifier).loginWithGoogle(
              idToken: credential.idToken,
              role: extra.role,
              nis: extra.nis,
            );
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = 'Gagal masuk dengan Google. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _googleLoading = false);
      }
    }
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
              onPressed: _googleLoading ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    'atau',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textTertiary,
                        ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              key: const Key('login-google'),
              label: 'Masuk dengan Google',
              variant: AppButtonVariant.secondary,
              icon: Icons.g_mobiledata_rounded,
              loading: _googleLoading,
              onPressed: _loading ? null : _submitGoogle,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Khusus akun Siswa dan Orang Tua',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleRoleNisSheet extends StatefulWidget {
  const _GoogleRoleNisSheet({
    required this.email,
    this.initialError,
  });

  final String email;
  final String? initialError;

  @override
  State<_GoogleRoleNisSheet> createState() => _GoogleRoleNisSheetState();
}

class _GoogleRoleNisSheetState extends State<_GoogleRoleNisSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nisController = TextEditingController();
  UserRole _role = UserRole.siswa;

  @override
  void dispose() {
    _nisController.dispose();
    super.dispose();
  }

  void _confirm() {
    final form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    Navigator.of(context).pop((
      role: _role,
      nis: _nisController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.xl + bottomInset,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Lengkapi Data Akun Google',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              widget.initialError ??
                  'Akun ${widget.email} perlu dihubungkan dengan peran dan NIS.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<UserRole>(
              segments: const [
                ButtonSegment(
                  value: UserRole.siswa,
                  label: Text('Siswa'),
                  icon: Icon(Icons.school_outlined, size: 18),
                ),
                ButtonSegment(
                  value: UserRole.orangTua,
                  label: Text('Orang Tua'),
                  icon: Icon(Icons.family_restroom_outlined, size: 18),
                ),
              ],
              selected: {_role},
              onSelectionChanged: (selected) {
                setState(() => _role = selected.first);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('google-nis'),
              label: _role == UserRole.orangTua ? 'NIS Anak' : 'NIS',
              hint: _role == UserRole.orangTua
                  ? 'Masukkan NIS anak'
                  : 'Masukkan NIS Anda',
              controller: _nisController,
              validator: Validators.nis,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              key: const Key('google-nis-submit'),
              label: 'Lanjutkan Masuk',
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}
