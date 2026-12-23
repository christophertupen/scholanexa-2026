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
import '../../shared/models/user_profile.dart';
import '../state/providers.dart';
import '../widgets/auth_scaffold.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nisController = TextEditingController();
  final _alamatController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  UserRole _role = UserRole.siswa;
  bool _loading = false;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _nameController.dispose();
    _nisController.dispose();
    _alamatController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  bool get _isSiswa => _role == UserRole.siswa;

  void _tampilkanError(String message) {
    if (!mounted) {
      return;
    }

    showAppErrorDialog(
      context,
      title: 'Pendaftaran Gagal',
      message: message,
    );
  }

  void _clearError(String field) {
    if (!_fieldErrors.containsKey(field)) {
      return;
    }

    setState(() {
      _fieldErrors = Map.of(_fieldErrors)..remove(field);
    });
  }

  void _selectRole(UserRole role) {
    if (_role == role) {
      return;
    }

    setState(() {
      _role = role;
      _fieldErrors = {};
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
      _fieldErrors = {};
    });

    try {
      final result = await ref.read(authControllerProvider.notifier).register(
            role: _role,
            name: _nameController.text.trim(),
            nis: _nisController.text.trim(),
            nomorTelepon: _phoneController.text.trim(),
            alamat: _isSiswa ? _alamatController.text.trim() : null,
            email: _emailController.text.trim(),
            password: _passwordController.text,
            passwordConfirmation: _confirmationController.text,
          );

      if (!mounted) {
        return;
      }

      final location = Uri(
        path: '/otp',
        queryParameters: {
          'email': result.email,
          'role': _role.value,
          'sent': result.emailSent ? '1' : '0',
        },
      ).toString();

      context.pushReplacement(location);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _fieldErrors = error.fieldErrors.map(
          (key, value) => MapEntry(key, value.first),
        );
      });
      _tampilkanError(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }

      _tampilkanError('Pendaftaran gagal. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Pendaftaran Akun',
      inlineTitle: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RoleSelector(
              value: _role,
              onChanged: _selectRole,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              key: const Key('register-name'),
              label: 'Nama Lengkap',
              hint: _isSiswa ? 'Contoh: Raka Pratama' : 'Nama orang tua',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              controller: _nameController,
              validator: Validators.name,
              serverError: _fieldErrors['name'],
              autofillHints: const [AutofillHints.name],
              onChanged: (_) => _clearError('name'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('register-nis'),
              label: _isSiswa ? 'NIS' : 'Nomor Induk Siswa (NIS) Anak',
              hint: _isSiswa ? 'Masukkan NIS Anda' : 'Masukkan NIS anak Anda',
              textInputAction: TextInputAction.next,
              controller: _nisController,
              validator: Validators.nis,
              serverError: _fieldErrors['nis'],
              onChanged: (_) => _clearError('nis'),
            ),
            if (_isSiswa) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Kelas akan diisi oleh admin sekolah setelah pendaftaran.',
                key: const Key('register-kelas-info'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (_isSiswa) ...[
              AppTextField(
                key: const Key('register-address'),
                label: 'Alamat',
                hint: 'Alamat tempat tinggal',
                keyboardType: TextInputType.streetAddress,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLines: 2,
                controller: _alamatController,
                validator: Validators.address,
                serverError: _fieldErrors['alamat'],
                autofillHints: const [AutofillHints.fullStreetAddress],
                onChanged: (_) => _clearError('alamat'),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppTextField(
              key: const Key('register-phone'),
              label: 'Nomor Telepon',
              hint: 'Contoh: 081234567890',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              controller: _phoneController,
              validator: Validators.phone,
              serverError: _fieldErrors['nomor_telepon'],
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: (_) => _clearError('nomor_telepon'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('register-email'),
              label: 'Alamat Email',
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
              key: const Key('register-password'),
              label: 'Kata Sandi',
              hint: 'Minimal 8 karakter unik',
              obscureText: true,
              textInputAction: TextInputAction.next,
              controller: _passwordController,
              validator: Validators.password,
              serverError: _fieldErrors['password'],
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _clearError('password'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('register-password-confirmation'),
              label: 'Konfirmasi Kata Sandi',
              hint: 'Ulangi kata sandi di atas',
              obscureText: true,
              textInputAction: TextInputAction.done,
              controller: _confirmationController,
              validator: (value) => Validators.passwordConfirmation(
                value,
                _passwordController.text,
              ),
              serverError: _fieldErrors['password_confirmation'],
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _clearError('password_confirmation'),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              key: const Key('register-submit'),
              label: 'Lanjutkan Pendaftaran',
              trailingIcon: Icons.arrow_forward_rounded,
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.lg),
            const _StepDots(),
          ],
        ),
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({
    required this.value,
    required this.onChanged,
  });

  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleOption(
              label: 'Siswa',
              icon: Icons.school_outlined,
              selected: value == UserRole.siswa,
              onTap: () => onChanged(UserRole.siswa),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _RoleOption(
              label: 'Orang Tua',
              icon: Icons.family_restroom_rounded,
              selected: value == UserRole.orangTua,
              onTap: () => onChanged(UserRole.orangTua),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.white : AppColors.textSecondary;

    return Material(
      color: selected ? AppColors.navy : AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.navy.withOpacity(0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.1,
                    leadingDistribution: TextLeadingDistribution.even,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 28,
          height: 6,
          decoration: BoxDecoration(
            color: AppColors.authCoral,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          width: 18,
          height: 6,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }
}
