import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../guru/home_page.dart';
import '../auth/pages/forgot_password_page.dart';
import '../auth/pages/login_page.dart';
import '../auth/pages/otp_page.dart';
import '../auth/pages/register_page.dart';
import '../auth/pages/splash_page.dart';
import '../auth/state/auth_state.dart';
import '../auth/state/providers.dart';
import '../orangtua/home_page.dart';
import '../siswa/home_page.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/app_button.dart';
import 'auth_redirect.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);

      return authRedirect(auth: auth, location: state.matchedLocation);
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final query = state.uri.queryParameters;

          return OtpPage(
            email: query['email'],
            emailSent: query['sent'] != '0',
          );
        },
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/siswa',
        builder: (context, state) => const SiswaHomePage(),
      ),
      GoRoute(
        path: '/guru',
        builder: (context, state) => const GuruHomePage(),
      ),
      GoRoute(
        path: '/orangtua',
        builder: (context, state) => const OrangTuaHomePage(),
      ),
    ],
    errorBuilder: (context, state) => _NotFoundPage(
      message: state.error?.toString(),
    ),
  );
});

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      notifyListeners();
    });
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.explore_off_outlined,
                    size: 28,
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Halaman tidak ditemukan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message ?? 'Alamat yang Anda buka tidak tersedia.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Kembali ke beranda',
                  expanded: false,
                  onPressed: () => context.go('/login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
