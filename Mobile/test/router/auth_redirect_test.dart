import 'package:flutter_test/flutter_test.dart';
import 'package:projek/Landingpage/state/auth_state.dart';
import 'package:projek/router/auth_redirect.dart';

import '../helpers/fake_auth.dart';

void main() {
  group('authRedirect saat status unknown', () {
    test('menahan di splash', () {
      const auth = AuthState.unknown();

      expect(authRedirect(auth: auth, location: '/splash'), isNull);
      expect(authRedirect(auth: auth, location: '/login'), '/splash');
      expect(authRedirect(auth: auth, location: '/siswa'), '/splash');
    });
  });

  group('authRedirect saat belum login', () {
    const auth = AuthState.unauthenticated();

    test('mengizinkan halaman auth', () {
      for (final location in authRoutes) {
        expect(authRedirect(auth: auth, location: location), isNull);
      }
    });

    test('mengarahkan halaman privat ke login', () {
      expect(authRedirect(auth: auth, location: '/'), '/login');
      expect(authRedirect(auth: auth, location: '/siswa'), '/login');
      expect(authRedirect(auth: auth, location: '/guru'), '/login');
      expect(authRedirect(auth: auth, location: '/orangtua'), '/login');
    });
  });

  group('authRedirect saat login sebagai siswa', () {
    final auth = AuthState.authenticated(siswaUser());

    test('halaman auth diarahkan ke beranda siswa', () {
      for (final location in authRoutes) {
        expect(authRedirect(auth: auth, location: location), '/siswa');
      }
      expect(authRedirect(auth: auth, location: '/splash'), '/siswa');
      expect(authRedirect(auth: auth, location: '/'), '/siswa');
    });

    test('halaman siswa boleh dibuka', () {
      expect(authRedirect(auth: auth, location: '/siswa'), isNull);
      expect(authRedirect(auth: auth, location: '/siswa/jadwal'), isNull);
    });

    test('role lain dikembalikan ke beranda sendiri', () {
      expect(authRedirect(auth: auth, location: '/guru'), '/siswa');
      expect(authRedirect(auth: auth, location: '/orangtua'), '/siswa');
    });
  });

  group('authRedirect role guru dan orang tua', () {
    test('guru tidak boleh membuka halaman siswa', () {
      final auth = AuthState.authenticated(guruUser());

      expect(authRedirect(auth: auth, location: '/siswa'), '/guru');
      expect(authRedirect(auth: auth, location: '/guru'), isNull);
      expect(authRedirect(auth: auth, location: '/login'), '/guru');
    });

    test('orang tua tidak boleh membuka halaman guru', () {
      final auth = AuthState.authenticated(orangTuaUser());

      expect(authRedirect(auth: auth, location: '/guru'), '/orangtua');
      expect(authRedirect(auth: auth, location: '/orangtua'), isNull);
    });
  });

  test('role web tidak membuat loop redirect di halaman login', () {
    final auth = AuthState.authenticated(adminUser());

    expect(authRedirect(auth: auth, location: '/login'), isNull);
    expect(authRedirect(auth: auth, location: '/siswa'), '/login');
  });
}
