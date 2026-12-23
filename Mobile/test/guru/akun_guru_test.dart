import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/auth/pages/forgot_password_page.dart';
import 'package:projek/auth/state/auth_controller.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/guru/akun/akun_page.dart';
import 'package:projek/guru/models/guru_models.dart';
import 'package:projek/guru/state/guru_providers.dart';

import '../helpers/fake_auth.dart';

Future<AuthController> _controllerFor(FakeAuthRepository repository) async {
  final tokenStore = FakeTokenStore(
    token: 'token-guru',
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  final controller = AuthController(
    repository: repository,
    tokenStorage: tokenStore,
  );
  await controller.bootstrap();

  return controller;
}

Widget _akunGuru(AuthController controller) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith((ref) => controller),
      guruProfilProvider.overrideWith(
        (ref) async => const GuruProfil(
          guruId: 20,
          nip: '198701012010012001',
          nama: 'Ratna Wulandari',
          mataPelajaran: [
            MataPelajaranGuru(id: 1, nama: 'Matematika'),
          ],
        ),
      ),
    ],
    child: const MaterialApp(
      home: Scaffold(body: AkunGuruPage()),
    ),
  );
}

void main() {
  testWidgets('akun guru membuka halaman Bantuan', (tester) async {
    final repository = FakeAuthRepository()..meUser = guruUser();
    final controller = await _controllerFor(repository);

    await tester.pumpWidget(_akunGuru(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Bantuan'));
    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();

    expect(find.text('Pertanyaan Umum'), findsOneWidget);
    expect(
      find.textContaining('Bagaimana cara mengisi absensi'),
      findsOneWidget,
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Akun'), findsOneWidget);
  });

  testWidgets('akun guru membuka Pengaturan dan atur ulang kata sandi',
      (tester) async {
    final repository = FakeAuthRepository()..meUser = guruUser();
    final controller = await _controllerFor(repository);

    await tester.pumpWidget(_akunGuru(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('guru-pengaturan')));
    await tester.pumpAndSettle();

    expect(find.text('Informasi Akun'), findsOneWidget);
    expect(find.text('198701012010012001'), findsOneWidget);
    expect(find.text('Matematika'), findsOneWidget);
    expect(find.text('Tentang Aplikasi'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('pengaturan-guru-ubah-sandi')),
    );
    await tester.tap(find.byKey(const Key('pengaturan-guru-ubah-sandi')));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordPage), findsOneWidget);
  });
}
