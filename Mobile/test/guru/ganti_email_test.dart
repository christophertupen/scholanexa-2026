import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/guru/akun/akun_page.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/state/guru_providers.dart';
import 'package:projek/auth/pages/change_email_page.dart';
import 'package:projek/auth/state/auth_controller.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/core/network/api_exception.dart';

import '../helpers/fake_auth.dart';

Future<AuthController> _controllerFor(
  FakeAuthRepository repository, {
  String token = 'token-guru',
}) async {
  final tokenStore = FakeTokenStore(
    token: token,
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  final controller = AuthController(
    repository: repository,
    tokenStorage: tokenStore,
  );
  await controller.bootstrap();

  return controller;
}

Widget _halamanPembuka(AuthController controller) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith((ref) => controller),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              key: const Key('buka-ganti-email'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GantiEmailPage()),
              ),
              child: const Text('Buka Ganti Email'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Ganti email dengan OTP', () {
    testWidgets('mengirim OTP ke email baru lalu menyimpan email baru',
        (tester) async {
      final repository = FakeAuthRepository()..meUser = guruUser();
      final controller = await _controllerFor(repository);
      repository.emailChangeUser = guruUser(
        email: 'guru.baru@scholanexa.test',
      );

      await tester.pumpWidget(_halamanPembuka(controller));
      await tester.tap(find.byKey(const Key('buka-ganti-email')));
      await tester.pumpAndSettle();

      expect(find.text('guru1@scholanexa.test'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('ganti-email-email')),
        'guru.baru@scholanexa.test',
      );
      await tester.tap(find.byKey(const Key('ganti-email-kirim')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(repository.emailChangeRequestCalls, 1);
      expect(repository.lastEmailChangeEmail, 'guru.baru@scholanexa.test');
      expect(find.byKey(const Key('ganti-email-kode')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('ganti-email-kode')),
        '123456',
      );
      await tester.tap(find.byKey(const Key('ganti-email-simpan')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(repository.emailChangeVerifyCalls, 1);
      expect(repository.lastEmailChangeCode, '123456');
      expect(controller.state.user?.email, 'guru.baru@scholanexa.test');
      expect(find.byKey(const Key('buka-ganti-email')), findsOneWidget);
    });

    testWidgets('menolak email baru yang sama dengan email saat ini',
        (tester) async {
      final repository = FakeAuthRepository()..meUser = guruUser();
      final controller = await _controllerFor(repository);

      await tester.pumpWidget(_halamanPembuka(controller));
      await tester.tap(find.byKey(const Key('buka-ganti-email')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('ganti-email-email')),
        'guru1@scholanexa.test',
      );
      await tester.tap(find.byKey(const Key('ganti-email-kirim')));
      await tester.pump();

      expect(repository.emailChangeRequestCalls, 0);
      expect(
        find.text('Email baru tidak boleh sama dengan email saat ini.'),
        findsWidgets,
      );
    });

    testWidgets('menampilkan error server saat email sudah dipakai',
        (tester) async {
      final repository = FakeAuthRepository()..meUser = guruUser();
      repository.emailChangeRequestError = const ApiException(
        message: 'Email sudah digunakan akun lain.',
        statusCode: 422,
        fieldErrors: {
          'email': ['Email sudah digunakan akun lain.'],
        },
      );
      final controller = await _controllerFor(repository);

      await tester.pumpWidget(_halamanPembuka(controller));
      await tester.tap(find.byKey(const Key('buka-ganti-email')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('ganti-email-email')),
        'dipakai@scholanexa.test',
      );
      await tester.tap(find.byKey(const Key('ganti-email-kirim')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(repository.emailChangeRequestCalls, 1);
      expect(
        find.text('Email sudah digunakan akun lain.'),
        findsWidgets,
      );
    });

    testWidgets('akun guru membuka halaman Ganti Email', (tester) async {
      final repository = FakeAuthRepository()..meUser = guruUser();
      final controller = await _controllerFor(repository);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith((ref) => controller),
            guruProfilProvider.overrideWith(
              (ref) async => const GuruProfil(
                guruId: 20,
                nip: '198701012010012001',
                nama: 'Ratna Wulandari',
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: AkunGuruPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ganti Email'));
      await tester.pumpAndSettle();

      expect(find.byType(GantiEmailPage), findsOneWidget);
    });
  });
}
