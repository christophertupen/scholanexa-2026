import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/auth/pages/otp_page.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/auth/widgets/scholanexa_logo.dart';
import 'package:projek/shared/models/jadwal_item.dart';
import 'package:projek/shared/models/tagihan_item.dart';
import 'package:projek/siswa/data/tagihan_repository.dart';
import 'package:projek/siswa/models/tugas_ringkasan.dart';
import 'package:projek/siswa/state/belajar_providers.dart';
import 'package:projek/siswa/state/jadwal_providers.dart';
import 'package:projek/siswa/state/ringkasan_providers.dart';
import 'package:projek/siswa/state/tagihan_providers.dart';
import 'package:projek/app.dart';
import 'package:projek/core/network/api_exception.dart';
import 'package:projek/core/theme/app_theme.dart';

import 'helpers/fake_auth.dart';
import 'helpers/fake_belajar.dart';
import 'helpers/fake_jadwal.dart';
import 'helpers/fake_ringkasan.dart';

/// Tagihan kosong agar beranda tidak memicu permintaan jaringan saat tes.
class _FakeTagihanSiswaRepository implements TagihanSiswaRepository {
  @override
  Future<List<TagihanItem>> tagihan() async => const [];
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeAuthRepository repository,
  required FakeTokenStore tokenStore,
  FakeJadwalRepository? jadwalRepository,
  FakeTugasRepository? tugasRepository,
  FakeNilaiRepository? nilaiRepository,
  FakeBelajarRepository? belajarRepository,
  FakePemilihBerkas? pemilihBerkas,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStore),
        authRepositoryProvider.overrideWithValue(repository),
        googleAuthClientProvider.overrideWithValue(FakeGoogleAuthClient()),
        jadwalRepositoryProvider.overrideWithValue(
          jadwalRepository ?? FakeJadwalRepository(),
        ),
        tugasRepositoryProvider.overrideWithValue(
          tugasRepository ?? FakeTugasRepository(),
        ),
        nilaiRepositoryProvider.overrideWithValue(
          nilaiRepository ?? FakeNilaiRepository(),
        ),
        belajarRepositoryProvider.overrideWithValue(
          belajarRepository ?? FakeBelajarRepository(),
        ),
        tagihanSiswaRepositoryProvider.overrideWithValue(
          _FakeTagihanSiswaRepository(),
        ),
        pemilihBerkasProvider.overrideWithValue(
          pemilihBerkas ?? FakePemilihBerkas(),
        ),
      ],
      child: const ScholaNexaApp(),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Future<void> _enterText(
  WidgetTester tester,
  String key,
  String value,
) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );

  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  testWidgets('splash mengarahkan ke login saat belum ada sesi',
      (tester) async {
    final repository = FakeAuthRepository();
    final tokenStore = FakeTokenStore();

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
    );

    expect(find.text('Masuk ke Akun'), findsOneWidget);
    expect(find.text('Daftar sekarang'), findsOneWidget);
    expect(find.byType(ScholaNexaLogo), findsOneWidget);
    expect(repository.meCalls, 0);
    expect(tokenStore.clearCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('login siswa berhasil masuk ke beranda siswa', (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final jadwalRepository = FakeJadwalRepository(
      items: [
        jadwalItem(id: 1, mataPelajaran: 'Matematika Wajib'),
        jadwalItem(
          id: 2,
          jamMulai: '09:15',
          jamSelesai: '10:45',
          ruang: 'Lab Fisika',
          mataPelajaran: 'Fisika Dasar',
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      jadwalRepository: jadwalRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(repository.lastLoginEmail, 'siswa1@scholanexa.test');
    expect(tokenStore.token, 'token-siswa');
    expect(find.text('Aktivitas Hari Ini'), findsOneWidget);
    expect(find.textContaining('Raka Pratama'), findsWidgets);
    expect(find.text('Matematika Wajib'), findsOneWidget);
    expect(find.text('Fisika Dasar'), findsOneWidget);
    expect(jadwalRepository.calls, 1);
    expect(jadwalRepository.lastHari, namaHariIndonesia(DateTime.now()));

    await _tap(tester, find.byKey(const Key('siswa-tab-akun')));
    await tester.pumpAndSettle();

    expect(find.textContaining('NIS 2026001'), findsOneWidget);

    await _tap(tester, find.text('Bantuan'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan Umum'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Ganti Email'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ganti-email-email')), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    final akunScroll = find.descendant(
      of: find.byKey(const Key('siswa-akun-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout-button')),
      200,
      scrollable: akunScroll,
    );
    await tester.pumpAndSettle();

    expect(find.text('Keluar'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('logout-button')));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun'), findsOneWidget);
    expect(tokenStore.token, isNull);
  });

  testWidgets('beranda menampilkan keadaan kosong tanpa jadwal',
      (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada jadwal hari ini.'), findsOneWidget);
  });

  testWidgets('beranda menampilkan kegagalan jadwal dan bisa mencoba lagi', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final jadwalRepository = FakeJadwalRepository()
      ..error = const ApiException(message: 'Jaringan bermasalah.');

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      jadwalRepository: jadwalRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal belum bisa dimuat.'), findsOneWidget);

    await _tap(tester, find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(jadwalRepository.calls, 2);
  });

  testWidgets('validasi form menahan submit dan menampilkan error', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final tokenStore = FakeTokenStore();

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
    );

    await _enterText(tester, 'login-email', 'bukan-email');
    await _enterText(tester, 'login-password', '123');
    await _tap(tester, find.byKey(const Key('login-submit')));

    expect(repository.loginCalls, 0);
    expect(find.text('Format email tidak valid.'), findsOneWidget);
    expect(find.text('Password minimal 8 karakter.'), findsOneWidget);
  });

  testWidgets('error 401 tampil sebagai banner tanpa menyimpan token', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginError = const ApiException(
        statusCode: 401,
        message: 'Email atau password salah.',
      );
    final tokenStore = FakeTokenStore();

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'salah123');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(tokenStore.token, isNull);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
  });

  testWidgets('email belum terdaftar menampilkan pesan akun tidak terdaftar', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginError = const ApiException(
        statusCode: 401,
        message: 'Maaf, akun Anda tidak terdaftar.',
      );
    final tokenStore = FakeTokenStore();

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
    );

    await _enterText(tester, 'login-email', 'belum.ada@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Maaf, akun Anda tidak terdaftar.'), findsOneWidget);
    expect(tokenStore.token, isNull);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
  });

  testWidgets('beranda menampilkan ringkasan tugas dan rata-rata nilai', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final tugasRepository = FakeTugasRepository(
      data: const TugasRingkasan(total: 3, terkumpul: 1),
    );
    final nilaiRepository = FakeNilaiRepository(
      items: [
        nilaiItem(id: 1, mataPelajaran: 'Matematika Wajib', nilai: 90),
        nilaiItem(id: 2, mataPelajaran: 'Bahasa Indonesia', nilai: 87),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      tugasRepository: tugasRepository,
      nilaiRepository: nilaiRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    final berandaScroll = find.descendant(
      of: find.byKey(const Key('siswa-beranda-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('2 Tertunda'),
      250,
      scrollable: berandaScroll,
    );
    await tester.pumpAndSettle();

    expect(find.text('2 Tertunda'), findsOneWidget);
    expect(find.text('dari 3 tugas'), findsOneWidget);
    expect(find.text('88,5 / A'), findsOneWidget);
    expect(find.text('2 mata pelajaran'), findsOneWidget);
    expect(tugasRepository.calls, 1);
    expect(nilaiRepository.calls, 1);
  });

  testWidgets('tab jadwal menampilkan jadwal dan bisa berganti hari', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final jadwalRepository = FakeJadwalRepository(
      items: [
        jadwalItem(id: 1, mataPelajaran: 'Matematika Wajib'),
        jadwalItem(
          id: 2,
          jamMulai: '09:15',
          jamSelesai: '10:45',
          ruang: 'Lab Fisika',
          mataPelajaran: 'Fisika Dasar',
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      jadwalRepository: jadwalRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-jadwal')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('jadwal-title')), findsOneWidget);

    final daftarJadwal = find.byKey(const Key('jadwal-list'));
    expect(
      find.descendant(
        of: daftarJadwal,
        matching: find.text('Matematika Wajib'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: daftarJadwal,
        matching: find.text('Fisika Dasar'),
      ),
      findsOneWidget,
    );

    final hariIni = namaHariIndonesia(DateTime.now());
    final hariLain = hariIni == 'senin' ? 'selasa' : 'senin';

    await _tap(tester, find.byKey(Key('jadwal-hari-$hariLain')));
    await tester.pumpAndSettle();

    expect(jadwalRepository.lastHari, hariLain);
    expect(jadwalRepository.calls, 2);
  });

  testWidgets('tab jadwal tetap rapi pada layar ponsel 390x844', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final jadwalRepository = FakeJadwalRepository(
      items: [
        jadwalItem(id: 1, mataPelajaran: 'Matematika Wajib'),
        jadwalItem(
          id: 2,
          jamMulai: '09:15',
          jamSelesai: '10:45',
          ruang: 'Lab Fisika',
          mataPelajaran: 'Fisika Dasar',
        ),
        jadwalItem(
          id: 3,
          jamMulai: '11:00',
          jamSelesai: '12:30',
          ruang: 'R. 102',
          mataPelajaran: 'Bahasa Inggris',
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      jadwalRepository: jadwalRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    // Layar ponsel disimulasikan setelah login agar halaman auth tidak ikut
    // diukur dengan font uji Ahem yang lebih lebar dari font asli.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _tap(tester, find.byKey(const Key('siswa-tab-jadwal')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('jadwal-list')), findsOneWidget);
  });

  testWidgets('tab belajar menampilkan materi dan tugas nyata', (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      materiItems: [
        materiItem(id: 1, judul: 'Pengantar Aljabar'),
        materiItem(
          id: 2,
          judul: 'Teks Deskripsi',
          mataPelajaran: 'Bahasa Indonesia',
          guru: 'Bu Ratna',
        ),
      ],
      tugasItems: [
        tugasItem(id: 1, judul: 'Latihan Aljabar'),
        tugasItem(
          id: 2,
          judul: 'Menulis Teks Deskripsi',
          mataPelajaran: 'Bahasa Indonesia',
          guru: 'Bu Ratna',
          pengumpulan: pengumpulanItem(id: 7, tugasId: 2),
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('belajar-materi-list')), findsOneWidget);
    expect(find.text('Pengantar Aljabar'), findsOneWidget);
    expect(find.text('Teks Deskripsi'), findsOneWidget);
    expect(belajarRepository.materiCalls, 1);
    expect(belajarRepository.tugasCalls, 1);

    await _tap(tester, find.byKey(const Key('belajar-tab-tugas')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('belajar-tugas-list')), findsOneWidget);
    expect(find.text('Latihan Aljabar'), findsOneWidget);
    expect(find.text('Belum Dikumpul'), findsOneWidget);
    expect(find.text('Sudah Dikumpul'), findsOneWidget);
  });

  testWidgets('filter mata pelajaran menyaring daftar belajar', (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      materiItems: [
        materiItem(id: 1, judul: 'Pengantar Aljabar'),
        materiItem(
          id: 2,
          judul: 'Teks Deskripsi',
          mataPelajaran: 'Bahasa Indonesia',
          guru: 'Bu Ratna',
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('belajar-filter-Matematika')));
    await tester.pumpAndSettle();

    expect(find.text('Pengantar Aljabar'), findsOneWidget);
    expect(find.text('Teks Deskripsi'), findsNothing);

    await _tap(tester, find.byKey(const Key('belajar-filter-semua')));
    await tester.pumpAndSettle();

    expect(find.text('Pengantar Aljabar'), findsOneWidget);
    expect(find.text('Teks Deskripsi'), findsOneWidget);
  });

  testWidgets('detail tugas mengunggah berkas dan menandai sudah dikumpul',
      (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      tugasItems: [tugasItem(id: 1, judul: 'Latihan Aljabar')],
    );
    final pemilihBerkas = FakePemilihBerkas(berkas: berkasContoh());

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
      pemilihBerkas: pemilihBerkas,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('belajar-tab-tugas')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('tugas-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('tugas-detail-title')), findsOneWidget);
    expect(find.text('Belum Dikumpul'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('tugas-pilih-berkas')));
    await tester.pumpAndSettle();

    expect(pemilihBerkas.calls, 1);
    expect(find.byKey(const Key('tugas-berkas-baru')), findsOneWidget);
    expect(find.text('Jawaban_Raka.pdf'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('tugas-kumpulkan')));
    await tester.pumpAndSettle();

    expect(belajarRepository.kumpulCalls, 1);
    expect(belajarRepository.lastBerkas?.nama, 'Jawaban_Raka.pdf');
    expect(find.text('Sudah Dikumpul'), findsOneWidget);
    expect(find.byKey(const Key('tugas-ganti-berkas')), findsOneWidget);

    await _tap(tester, find.byKey(const Key('tugas-detail-back')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('belajar-tugas-list')), findsOneWidget);
    expect(find.text('Sudah Dikumpul'), findsOneWidget);
  });

  testWidgets('tugas lewat tenggat mengunci pengumpulan', (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      tugasItems: [
        tugasItem(
          id: 1,
          judul: 'Essay Descriptive Text',
          deadline: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('belajar-tab-tugas')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('tugas-1')));
    await tester.pumpAndSettle();

    expect(find.text('Terlambat'), findsOneWidget);
    expect(
      find.text('Pengumpulan ditutup karena melewati batas waktu'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tugas-pilih-berkas')), findsNothing);
  });

  testWidgets('detail tugas dinilai menampilkan nilai dan catatan guru',
      (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      tugasItems: [
        tugasItem(
          id: 1,
          judul: 'Latihan Soal Integral',
          pengumpulan: pengumpulanItem(
            id: 9,
            tugasId: 1,
            status: 'dinilai',
            nilai: 88,
            catatanGuru: 'Langkah pengerjaan sudah benar. Perhatikan nomor 7.',
            dinilaiOleh: 'Bu Sari Wulandari',
          ),
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('belajar-tab-tugas')));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('tugas-1')));
    await tester.pumpAndSettle();

    expect(find.text('Dinilai'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    expect(find.text('/100'), findsOneWidget);
    expect(find.text('Catatan Guru'), findsOneWidget);
    expect(
      find.text('Langkah pengerjaan sudah benar. Perhatikan nomor 7.'),
      findsOneWidget,
    );
    expect(find.text('Unggah Berkas Tugas'), findsNothing);
  });

  testWidgets('tab belajar dan detail tugas rapi pada layar 390x844',
      (tester) async {
    final repository = FakeAuthRepository()
      ..loginSession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();
    final belajarRepository = FakeBelajarRepository(
      materiItems: [
        materiItem(id: 1, judul: 'Pengantar Aljabar'),
        materiItem(
          id: 2,
          judul: 'Teks Deskripsi',
          mataPelajaran: 'Bahasa Indonesia',
          guru: 'Bu Ratna',
        ),
      ],
      tugasItems: [
        tugasItem(id: 1, judul: 'Latihan Aljabar'),
        tugasItem(
          id: 2,
          judul: 'Menulis Teks Deskripsi',
          mataPelajaran: 'Bahasa Indonesia',
          guru: 'Bu Ratna',
          pengumpulan: pengumpulanItem(id: 7, tugasId: 2),
        ),
      ],
    );

    await _pumpApp(
      tester,
      repository: repository,
      tokenStore: tokenStore,
      belajarRepository: belajarRepository,
    );

    await _enterText(tester, 'login-email', 'siswa1@scholanexa.test');
    await _enterText(tester, 'login-password', 'password');
    await _tap(tester, find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _tap(tester, find.byKey(const Key('siswa-tab-belajar')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('belajar-materi-list')), findsOneWidget);

    await _tap(tester, find.byKey(const Key('belajar-tab-tugas')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await _tap(tester, find.byKey(const Key('tugas-1')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('tugas-detail-title')), findsOneWidget);
  });

  testWidgets('OTP 4 digit memverifikasi dan menyimpan token', (tester) async {
    final repository = FakeAuthRepository()
      ..verifySession = sessionFor(siswaUser());
    final tokenStore = FakeTokenStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(tokenStore),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const OtpPage(email: 'siswa1@scholanexa.test'),
        ),
      ),
    );
    await tester.pump();

    for (final digit in ['1', '2', '3', '4']) {
      await _tap(tester, find.byKey(Key('otp-key-$digit')));
    }

    await _tap(tester, find.byKey(const Key('otp-submit')));
    await tester.pump();

    expect(repository.verifyCalls, 1);
    expect(repository.lastOtpCode, '1234');
    expect(tokenStore.token, 'token-siswa');

    // Hentikan timer countdown dengan membuang halaman.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
