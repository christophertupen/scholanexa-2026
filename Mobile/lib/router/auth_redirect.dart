import '../Landingpage/models/user_profile.dart';
import '../Landingpage/state/auth_state.dart';

/// Halaman yang boleh dibuka tanpa sesi.
const Set<String> authRoutes = {
  '/login',
  '/register',
  '/otp',
  '/forgot-password',
};

/// Aturan redirect tunggal yang dipakai GoRouter.
///
/// Dipisah dari widget agar mudah diuji tanpa membangun aplikasi penuh.
String? authRedirect({
  required AuthState auth,
  required String location,
}) {
  switch (auth.status) {
    case AuthStatus.unknown:
      return location == '/splash' ? null : '/splash';

    case AuthStatus.unauthenticated:
      return authRoutes.contains(location) ? null : '/login';

    case AuthStatus.authenticated:
      final user = auth.user;

      if (user == null || !user.role.canUseMobile) {
        // Jangan membuat loop redirect bila sudah berada di halaman login.
        return location == '/login' ? null : '/login';
      }

      final home = user.role.homePath;

      if (location == '/' ||
          location.isEmpty ||
          location == '/splash' ||
          authRoutes.contains(location)) {
        return home;
      }

      if (location.startsWith('/siswa') && user.role != UserRole.siswa) {
        return home;
      }

      if (location.startsWith('/guru') && user.role != UserRole.guru) {
        return home;
      }

      if (location.startsWith('/orangtua') && user.role != UserRole.orangTua) {
        return home;
      }

      return null;
  }
}
