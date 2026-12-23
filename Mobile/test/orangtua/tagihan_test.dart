import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/orangtua/data/orangtua_repository.dart';
import 'package:projek/orangtua/models/orangtua_models.dart';
import 'package:projek/shared/models/tagihan_item.dart';
import 'package:projek/orangtua/state/orangtua_providers.dart';
import 'package:projek/orangtua/tagihan/pembayaran_midtrans_page.dart';
import 'package:projek/orangtua/tagihan/tagihan_page.dart';
import 'package:projek/shared/absensi/absensi_item.dart';
import 'package:projek/shared/models/jadwal_item.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';

class _FakeTagihanRepository implements OrtuRepository {
  _FakeTagihanRepository(
    this._rows, {
    this.konfigurasi = const KonfigurasiPembayaran(
      enabled: true,
      isProduction: false,
      finishRedirectUrl: 'https://scholanexa.test/pembayaran/selesai',
    ),
  });

  final List<TagihanItem> _rows;
  final KonfigurasiPembayaran konfigurasi;
  int tagihanCalls = 0;
  int checkoutCalls = 0;
  List<int> checkoutTerakhir = const [];

  @override
  Future<List<TagihanItem>> tagihan() async {
    tagihanCalls++;

    return _rows;
  }

  @override
  Future<KonfigurasiPembayaran> konfigurasiPembayaran() async {
    return konfigurasi;
  }

  @override
  Future<HasilCheckout> checkout(List<int> tagihanIds) async {
    checkoutCalls++;
    checkoutTerakhir = tagihanIds;

    final total = _rows
        .where((item) => tagihanIds.contains(item.id))
        .fold<int>(0, (jumlah, item) => jumlah + item.nominal);

    return HasilCheckout(
      orderId: 'INV-TEST-1',
      redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/token',
      grossAmount: total,
      tagihanIds: tagihanIds,
    );
  }

  @override
  Future<ProfilOrtu> profil() async {
    return const ProfilOrtu(orangTuaId: 1, nama: 'Siti Rahayu', anak: []);
  }

  @override
  Future<List<JadwalItem>> jadwal(int siswaId, {String? hari}) async => [];

  @override
  Future<List<NilaiSemesterItem>> nilai(int siswaId) async => [];

  @override
  Future<List<AbsensiItem>> absensi(int siswaId) async => [];
}

class _FakeLauncher implements PembayaranLauncher {
  int calls = 0;
  String? url;
  String? orderId;
  String? finishRedirectUrl;
  bool? sandbox;

  @override
  Future<bool> buka(
    BuildContext context, {
    required String url,
    required String orderId,
    String? finishRedirectUrl,
    bool sandbox = false,
  }) async {
    calls++;
    this.url = url;
    this.orderId = orderId;
    this.finishRedirectUrl = finishRedirectUrl;
    this.sandbox = sandbox;

    return true;
  }
}

TagihanItem _tagihan({
  required int id,
  required String jenis,
  required int nominal,
  String? periode,
  String status = 'belum',
  String nama = 'Andi Pratama',
  String kelas = '10-A',
  DateTime? jatuhTempo,
  DateTime? paidAt,
  List<TransaksiPembayaranItem> transaksi = const [],
}) {
  return TagihanItem(
    id: id,
    siswaId: nama == 'Bunga Lestari' ? 101 : 100,
    jenis: jenis,
    periode: periode,
    nominal: nominal,
    jatuhTempo: jatuhTempo ?? DateTime(2027, 1, 10),
    status: status,
    paidAt: paidAt,
    siswaNama: nama,
    siswaKelas: kelas,
    nis: nama == 'Bunga Lestari' ? '2026002' : '2026001',
    createdAt: DateTime(2026, 11, 1),
    transaksi: transaksi,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required OrtuRepository repository,
  PembayaranLauncher? launcher,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ortuRepositoryProvider.overrideWithValue(repository),
        if (launcher != null)
          pembayaranLauncherProvider.overrideWithValue(launcher),
      ],
      child: const MaterialApp(
        home: Scaffold(body: TagihanOrtuPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan tagihan aktif dan menghitung total pilihan',
      (tester) async {
    final repository = _FakeTagihanRepository([
      _tagihan(id: 1, jenis: 'spp', periode: '2026-11', nominal: 450000),
      _tagihan(
        id: 2,
        jenis: 'seragam',
        nominal: 250000,
        nama: 'Bunga Lestari',
        kelas: '10-B',
      ),
    ]);

    await _pump(tester, repository: repository);

    expect(find.text('SPP November 2026'), findsOneWidget);
    expect(find.text('Seragam'), findsOneWidget);
    expect(find.text('Andi Pratama (Kelas 10-A)'), findsOneWidget);
    expect(find.text('Bunga Lestari (Kelas 10-B)'), findsOneWidget);
    expect(find.text('Belum Dibayar'), findsNWidgets(2));
    expect(find.byKey(const Key('bayar-tagihan')), findsNothing);

    await tester.tap(find.byKey(const Key('tagihan-1')));
    await tester.pumpAndSettle();

    expect(find.text('Total Dipilih (1 Tagihan)'), findsOneWidget);
    expect(find.text('Rp450.000'), findsWidgets);

    await tester.tap(find.byKey(const Key('tagihan-2')));
    await tester.pumpAndSettle();

    expect(find.text('Total Dipilih (2 Tagihan)'), findsOneWidget);
    expect(find.text('Rp700.000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tagihan-1')));
    await tester.pumpAndSettle();

    expect(find.text('Total Dipilih (1 Tagihan)'), findsOneWidget);
    expect(find.text('Rp250.000'), findsWidgets);
  });

  testWidgets('membayar tagihan terpilih membuka halaman pembayaran',
      (tester) async {
    final repository = _FakeTagihanRepository([
      _tagihan(id: 1, jenis: 'spp', periode: '2026-11', nominal: 450000),
      _tagihan(id: 2, jenis: 'buku', periode: '2026-12', nominal: 300000),
    ]);
    final launcher = _FakeLauncher();

    await _pump(tester, repository: repository, launcher: launcher);

    await tester.tap(find.byKey(const Key('tagihan-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bayar-tagihan')));
    await tester.pumpAndSettle();

    expect(repository.checkoutCalls, 1);
    expect(repository.checkoutTerakhir, [2]);
    expect(launcher.calls, 1);
    expect(launcher.orderId, 'INV-TEST-1');
    expect(launcher.url, contains('midtrans'));
    expect(
      find.text(
        'Pembayaran diproses. Status tagihan diperbarui otomatis '
        'setelah konfirmasi Midtrans.',
      ),
      findsOneWidget,
    );
    expect(launcher.finishRedirectUrl, 'https://scholanexa.test/pembayaran/selesai');
    expect(launcher.sandbox, isTrue);
  });

  testWidgets('riwayat menampilkan transaksi dan detailnya', (tester) async {
    final repository = _FakeTagihanRepository([
      _tagihan(
        id: 3,
        jenis: 'spp',
        periode: '2026-10',
        nominal: 450000,
        status: 'lunas',
        paidAt: DateTime(2026, 10, 8),
        transaksi: [
          TransaksiPembayaranItem(
            id: 9,
            orderId: 'INV-2026-0009',
            grossAmount: 450000,
            tagihanIds: const [3],
            paymentType: 'qris',
            status: 'settlement',
            paidAt: DateTime(2026, 10, 8),
            createdAt: DateTime(2026, 10, 8),
          ),
        ],
      ),
      _tagihan(
        id: 4,
        jenis: 'buku',
        periode: '2026-11',
        nominal: 300000,
        transaksi: [
          TransaksiPembayaranItem(
            id: 10,
            orderId: 'INV-2026-0010',
            grossAmount: 300000,
            tagihanIds: const [4],
            status: 'pending',
            redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/abc',
            createdAt: DateTime(2026, 11, 2),
          ),
        ],
      ),
    ]);

    await _pump(tester, repository: repository);

    await tester.tap(find.byKey(const Key('tab-riwayat')));
    await tester.pumpAndSettle();

    expect(find.text('SPP Oktober 2026'), findsOneWidget);
    expect(find.text('Buku Paket November 2026'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.textContaining('QRIS'), findsOneWidget);

    await tester.tap(find.text('SPP Oktober 2026'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('#INV-2026-0009'), findsOneWidget);
    expect(find.text('Total pembayaran'), findsOneWidget);
    expect(find.text('Rp450.000'), findsWidgets);
  });

  testWidgets('rincian biaya menampilkan nominal dan total', (tester) async {
    final repository = _FakeTagihanRepository([
      _tagihan(id: 1, jenis: 'spp', periode: '2026-11', nominal: 450000),
    ]);

    await _pump(tester, repository: repository);

    await tester.tap(find.text('Rincian Biaya').first);
    await tester.pumpAndSettle();

    expect(find.text('Nominal tagihan'), findsOneWidget);
    expect(find.text('Biaya admin'), findsOneWidget);
    expect(find.text('Total pembayaran'), findsOneWidget);
    expect(find.text('Rp450.000'), findsWidgets);
    expect(find.text('#INV-2026-0001'), findsOneWidget);
  });

  testWidgets('tagihan kosong menampilkan keadaan lunas', (tester) async {
    final repository = _FakeTagihanRepository(const []);

    await _pump(tester, repository: repository);

    expect(find.text('Semua tagihan lunas'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab-riwayat')));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets('pembayaran nonaktif menampilkan pemberitahuan dan tombol mati',
      (tester) async {
    final repository = _FakeTagihanRepository(
      [_tagihan(id: 1, jenis: 'spp', periode: '2026-11', nominal: 450000)],
      konfigurasi: const KonfigurasiPembayaran(enabled: false),
    );
    final launcher = _FakeLauncher();

    await _pump(tester, repository: repository, launcher: launcher);

    expect(find.byKey(const Key('pembayaran-nonaktif')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tagihan-1')));
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran Online Belum Aktif'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bayar-tagihan')));
    await tester.pumpAndSettle();

    expect(repository.checkoutCalls, 0);
    expect(launcher.calls, 0);
  });

  test('deteksi halaman selesai memakai host dan path yang sama', () {
    const target = 'https://scholanexa.test/pembayaran/selesai';

    expect(halamanPembayaranSelesai(target, target), isTrue);
    expect(
      halamanPembayaranSelesai('scholanexa://pembayaran/selesai', ''),
      isTrue,
    );
    expect(
      halamanPembayaranSelesai('https://jahat.test/pembayaran/selesai', target),
      isFalse,
    );
    expect(
      halamanPembayaranSelesai(
        'https://scholanexa.test/pembayaran/lain',
        target,
      ),
      isFalse,
    );
  });

  test('skema WebView pembayaran membatasi tautan eksternal', () {
    expect(skemaPembayaranAman('https'), isTrue);
    expect(skemaPembayaranAman('http'), isTrue);
    expect(skemaPembayaranAman('intent'), isFalse);
    expect(skemaPembayaranAman('gojek'), isFalse);
  });
}
