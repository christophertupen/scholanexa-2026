import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/auth/data/google_auth_client.dart';
import 'package:projek/shared/models/user_profile.dart';
import 'package:projek/auth/state/auth_controller.dart';
import 'package:projek/auth/state/auth_state.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/app.dart';
import 'package:projek/core/network/api_exception.dart';

import '../helpers/fake_auth.dart';
import '../helpers/fake_belajar.dart';
import '../helpers/fake_jadwal.dart';
import '../helpers/fake_ringkasan.dart';

import 'package:projek/siswa/state/belajar_providers.dart';
import 'package:projek/siswa/state/jadwal_providers.dart';
import 'package:projek/siswa/state/ringkasan_providers.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeAuthRepository repository,
  required FakeTokenStore tokenStore,
  required FakeGoogleAuthClient googleClient,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStore),
        authRepositoryProvider.overrideWithValue(repository),
        googleAuthClientProvider.overrideWithValue(googleClient),
        jadwalRepositoryProvider.overrideWithValue(FakeJadwalRepository()),
        tugasRepositoryProvider.overrideWithValue(FakeTugasRepository()),
        nilaiRepositoryProvider.overrideWithValue(FakeNilaiRepository()),
        belajarRepositoryProvider.overrideWithValue(FakeBelajarRepository()),
      ],
      child: const ScholaNexaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AuthController Google & Reset Password', () {
    test('loginWithGoogle mengizinkan siswa dan menyimpan sesi', () async {
      final repo = FakeAuthRepository()
        ..googleSession = sessionFor(siswaUser());
      final tokenStore = FakeTokenStore();
      final googleClient = FakeGoogleAuthClient();
      final controller = AuthController(
        repository: repo,
        tokenStorage: tokenStore,
        googleAuthClient: googleClient,
      );

      await controller.loginWithGoogle(idToken: 'google-id-token');

      expect(repo.googleCalls, 1);
      expect(tokenStore.saveCalls, 1);
      expect(controller.state.status, AuthStatus.authenticated);
      expect(controller.state.user?.role, UserRole.siswa);
    });

    test('loginWithGoogle menolak role guru dan tidak menyimpan token',
        () async {
      final repo = FakeAuthRepository()..googleSession = sessionFor(guruUser());
      final tokenStore = FakeTokenStore();
      final controller = AuthController(
        repository: repo,
        tokenStorage: tokenStore,
      );

      await expectLater(
        controller.loginWithGoogle(idToken: 'google-id-token'),
        throwsA(isA<ApiException>()),
      );

      expect(tokenStore.saveCalls, 0);
      expect(controller.state.status, AuthStatus.unknown);
    });
  });

  group('LoginPage Google Sign-In UI', () {
    testWidgets('batal memilih akun Google tidak memanggil API',
        (tester) async {
      final repo = FakeAuthRepository();
      final tokenStore = FakeTokenStore();
      final googleClient = FakeGoogleAuthClient()..credential = null;

      await _pumpApp(
        tester,
        repository: repo,
        tokenStore: tokenStore,
        googleClient: googleClient,
      );

      await tester.ensureVisible(find.byKey(const Key('login-google')));
      await tester.tap(find.byKey(const Key('login-google')));
      await tester.pumpAndSettle();

      expect(googleClient.signInCalls, 1);
      expect(repo.googleCalls, 0);
    });

    testWidgets('login Google siswa berhasil masuk ke beranda siswa',
        (tester) async {
      final repo = FakeAuthRepository()
        ..googleSession = sessionFor(siswaUser());
      final tokenStore = FakeTokenStore();
      final googleClient = FakeGoogleAuthClient()
        ..credential = const GoogleAuthCredential(
          idToken: 'id-token-123',
          email: 'siswa1@gmail.com',
        );

      await _pumpApp(
        tester,
        repository: repo,
        tokenStore: tokenStore,
        googleClient: googleClient,
      );

      await tester.ensureVisible(find.byKey(const Key('login-google')));
      await tester.tap(find.byKey(const Key('login-google')));
      await tester.pumpAndSettle();

      expect(repo.googleCalls, 1);
      expect(repo.lastGoogleIdToken, 'id-token-123');
      expect(find.byKey(const Key('siswa-beranda-scroll')), findsOneWidget);
    });
  });

  group('ForgotPasswordPage Reset Flow', () {
    testWidgets('kirim kode reset lalu atur kata sandi baru kembali ke login',
        (tester) async {
      final repo = FakeAuthRepository();
      final tokenStore = FakeTokenStore();
      final googleClient = FakeGoogleAuthClient();

      await _pumpApp(
        tester,
        repository: repo,
        tokenStore: tokenStore,
        googleClient: googleClient,
      );

      await tester.tap(find.text('Lupa Kata Sandi?'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('forgot-email')),
        'siswa1@scholanexa.test',
      );
      await tester.tap(find.byKey(const Key('forgot-send-code')));
      await tester.pumpAndSettle();

      expect(repo.forgotCalls, 1);
      expect(find.text('Atur Kata Sandi Baru'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('reset-code')), '123456');
      await tester.enterText(
        find.byKey(const Key('reset-password')),
        'Rahasia123!',
      );
      await tester.enterText(
        find.byKey(const Key('reset-password-confirm')),
        'Rahasia123!',
      );
      await tester.pump();

      expect(find.text('Syarat Keamanan Terpenuhi'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('reset-submit')));
      await tester.tap(find.byKey(const Key('reset-submit')));
      await tester.pumpAndSettle();

      expect(repo.resetCalls, 1);
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
    });
  });
}
