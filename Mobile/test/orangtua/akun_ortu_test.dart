import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/auth/pages/change_email_page.dart';
import 'package:projek/auth/pages/forgot_password_page.dart';
import 'package:projek/auth/state/auth_controller.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/orangtua/akun/akun_page.dart';
import 'package:projek/orangtua/anak/detail_anak_page.dart';
import 'package:projek/orangtua/data/orangtua_repository.dart';
import 'package:projek/orangtua/models/orangtua_models.dart';
import 'package:projek/orangtua/state/orangtua_providers.dart';
import 'package:projek/shared/absensi/absensi_item.dart';
import 'package:projek/shared/models/jadwal_item.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';
import 'package:projek/shared/models/tagihan_item.dart';

import '../helpers/fake_auth.dart';

const _profil = ProfilOrtu(
  orangTuaId: 30,
  nama: 'Budi Santoso',
  anak: [
    AnakOrtu(
      siswaId: 10,
      nis: '2024001',
      nama: 'Rizky Pratama',
      kelas: 'XII IPA 2',
    ),
    AnakOrtu(
      siswaId: 11,
      nis: '2026002',
      nama: 'Salsa Pratama',
      kelas: 'X IPS 1',
    ),
  ],
);

class _FakeOrtuRepository implements OrtuRepository {
  @override
  Future<ProfilOrtu> profil() async => _profil;

  @override
  Future<List<JadwalItem>> jadwal(int siswaId, {String? hari}) async => [];

  @override
  Future<List<NilaiSemesterItem>> nilai(int siswaId) async => [];

  @override
  Future<List<AbsensiItem>> absensi(int siswaId) async => [];

  @override
  Future<List<TagihanItem>> tagihan() async => [];

  @override
  Future<KonfigurasiPembayaran> konfigurasiPembayaran() async {
    return const KonfigurasiPembayaran(enabled: true);
  }

  @override
  Future<HasilCheckout> checkout(List<int> tagihanIds) async {
    return HasilCheckout(
      orderId: 'INV-TEST',
      redirectUrl: '',
      grossAmount: 0,
      tagihanIds: tagihanIds,
    );
  }
}

Future<AuthController> _controllerFor(FakeAuthRepository repository) async {
  final tokenStore = FakeTokenStore(
    token: 'token-ortu',
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  final controller = AuthController(
    repository: repository,
    tokenStorage: tokenStore,
  );
  await controller.bootstrap();

  return controller;
}

Widget _akunOrtu(AuthController controller) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith((ref) => controller),
      ortuRepositoryProvider.overrideWithValue(_FakeOrtuRepository()),
      ortuProfilProvider.overrideWith((ref) async => _profil),
    ],
    child: const MaterialApp(
      home: Scaffold(body: AkunOrtuPage()),
    ),
  );
}

void main() {
  testWidgets('akun orang tua menampilkan email dan anak tertaut, lalu Bantuan',
      (tester) async {
    final repository = FakeAuthRepository()..meUser = orangTuaUser();
    final controller = await _controllerFor(repository);

    await tester.pumpWidget(_akunOrtu(controller));
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('orangtua1@scholanexa.test'), findsOneWidget);
    expect(find.text('ANAK TERHUBUNG'), findsOneWidget);
    expect(find.text('2 Terdaftar'), findsOneWidget);
    expect(find.text('Rizky Pratama'), findsOneWidget);
    expect(find.text('XII IPA 2 • NIS 2024001'), findsOneWidget);

    await tester.ensureVisible(find.text('Bantuan'));
    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();

    expect(find.text('Pertanyaan Umum'), findsOneWidget);
    expect(
      find.textContaining('Bagaimana cara membayar tagihan'),
      findsOneWidget,
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(AkunOrtuPage), findsOneWidget);
  });

  testWidgets('akun orang tua membuka Pengaturan dan atur ulang kata sandi',
      (tester) async {
    final repository = FakeAuthRepository()..meUser = orangTuaUser();
    final controller = await _controllerFor(repository);

    await tester.pumpWidget(_akunOrtu(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('ortu-pengaturan')));
    await tester.pumpAndSettle();

    expect(find.text('Informasi Akun'), findsOneWidget);
    expect(find.text('Jumlah Anak'), findsOneWidget);
    expect(find.text('2 anak'), findsOneWidget);
    expect(find.text('Anak Tertaut'), findsOneWidget);
    expect(find.text('Tentang Aplikasi'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('pengaturan-ortu-ubah-sandi')),
    );
    await tester.tap(find.byKey(const Key('pengaturan-ortu-ubah-sandi')));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordPage), findsOneWidget);
  });

  testWidgets('kartu anak membuka detail dan Ganti Email terbuka',
      (tester) async {
    final repository = FakeAuthRepository()..meUser = orangTuaUser();
    final controller = await _controllerFor(repository);

    await tester.pumpWidget(_akunOrtu(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('ortu-anak-10')));
    await tester.pumpAndSettle();

    expect(find.byType(DetailAnakPage), findsOneWidget);
    expect(find.text('Rizky Pratama'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ganti Email'));
    await tester.tap(find.text('Ganti Email'));
    await tester.pumpAndSettle();

    expect(find.byType(GantiEmailPage), findsOneWidget);
  });
}
