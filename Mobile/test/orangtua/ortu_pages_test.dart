import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:projek/orangtua/anak/anak_page.dart';
import 'package:projek/orangtua/beranda/beranda_page.dart';
import 'package:projek/orangtua/data/orangtua_repository.dart';
import 'package:projek/orangtua/models/orangtua_models.dart';
import 'package:projek/shared/models/tagihan_item.dart';
import 'package:projek/orangtua/state/orangtua_providers.dart';
import 'package:projek/shared/models/jadwal_item.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';
import 'package:projek/shared/absensi/absensi_item.dart';

class _FakeOrtuRepository implements OrtuRepository {
  int jadwalCalls = 0;
  int nilaiCalls = 0;
  int absensiCalls = 0;
  int tagihanCalls = 0;
  int checkoutCalls = 0;
  List<int> checkoutTerakhir = const [];

  @override
  Future<List<TagihanItem>> tagihan() async {
    tagihanCalls++;

    return [
      TagihanItem(
        id: 1,
        siswaId: 100,
        jenis: 'spp',
        periode: '2026-11',
        nominal: 450000,
        jatuhTempo: DateTime(2026, 11, 10),
        status: 'belum',
        siswaNama: 'Andi Pratama',
        siswaKelas: '10-A',
      ),
    ];
  }

  @override
  Future<KonfigurasiPembayaran> konfigurasiPembayaran() async {
    return const KonfigurasiPembayaran(enabled: true);
  }

  @override
  Future<HasilCheckout> checkout(List<int> tagihanIds) async {
    checkoutCalls++;
    checkoutTerakhir = tagihanIds;

    return HasilCheckout(
      orderId: 'INV-TEST',
      redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/test',
      grossAmount: 450000,
      tagihanIds: tagihanIds,
    );
  }

  @override
  Future<ProfilOrtu> profil() async {
    return const ProfilOrtu(
      orangTuaId: 1,
      nama: 'Siti Rahayu',
      anak: [
        AnakOrtu(
          siswaId: 100,
          nis: '2026001',
          nama: 'Andi Pratama',
          kelas: '10-A',
        ),
        AnakOrtu(
          siswaId: 101,
          nis: '2026002',
          nama: 'Bunga Lestari',
          kelas: '10-A',
        ),
      ],
    );
  }

  @override
  Future<List<JadwalItem>> jadwal(int siswaId, {String? hari}) async {
    jadwalCalls++;

    return [
      JadwalItem(
        id: siswaId,
        hari: namaHariIndonesia(DateTime.now()),
        jamMulai: '07:30',
        jamSelesai: '09:00',
        mataPelajaran: 'Matematika',
        guru: 'Budi Santoso',
        ruang: 'R-1',
      ),
    ];
  }

  @override
  Future<List<NilaiSemesterItem>> nilai(int siswaId) async {
    nilaiCalls++;

    return [
      NilaiSemesterItem(
        id: 1,
        semester: 'ganjil',
        mataPelajaran: siswaId == 100 ? 'Matematika' : 'Fisika',
        tahunAjaran: '2026/2027',
        guru: 'Budi Santoso',
        nilai: siswaId == 100 ? 88 : 79,
        catatanGuru: 'Terus berlatih.',
      ),
    ];
  }

  @override
  Future<List<AbsensiItem>> absensi(int siswaId) async {
    absensiCalls++;

    return [
      AbsensiItem(
        id: 1,
        jadwalId: 1,
        siswaId: siswaId,
        status: StatusKehadiran.hadir,
        tanggal: DateTime(2026, 12, 1),
        mataPelajaran: siswaId == 100 ? 'Matematika' : 'Fisika',
        jamMulai: '07:00',
        jamSelesai: '08:30',
      ),
      AbsensiItem(
        id: 2,
        jadwalId: 2,
        siswaId: siswaId,
        status: StatusKehadiran.alpa,
        tanggal: DateTime(2026, 11, 5),
        mataPelajaran: 'Bahasa Indonesia',
        keterangan: 'Tanpa keterangan.',
      ),
    ];
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('beranda orang tua menampilkan ringkasan dan bisa ganti anak',
      (tester) async {
    final repository = _FakeOrtuRepository();
    var tabDibuka = -1;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [ortuRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          home: Scaffold(
            body: BerandaOrtuPage(onOpenTab: (index) => tabDibuka = index),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Siti Rahayu'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsWidgets);
    expect(find.text('Matematika'), findsWidgets);
    expect(repository.jadwalCalls, greaterThanOrEqualTo(1));
    expect(find.text('Tagihan Sekolah'), findsOneWidget);
    expect(find.text('Belum Dibayar'), findsOneWidget);
    expect(find.text('Rp450.000'), findsOneWidget);

    await tester.tap(find.text('Lihat Tagihan'));
    await tester.pumpAndSettle();

    expect(tabDibuka, 2);

    await tester.tap(find.text('Bunga Lestari'));
    await tester.pumpAndSettle();

    expect(repository.nilaiCalls, greaterThanOrEqualTo(2));

    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Fisika'), findsOneWidget);
  });

  testWidgets('tab anak membuka detail jadwal, nilai, dan absensi',
      (tester) async {
    final repository = _FakeOrtuRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [ortuRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          home: Scaffold(body: AnakOrtuPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.text('Bunga Lestari'), findsOneWidget);

    await tester.tap(find.text('Andi Pratama'));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal'), findsOneWidget);
    expect(find.text('Nilai'), findsOneWidget);
    expect(find.text('Absensi'), findsWidgets);
    expect(find.text('Matematika'), findsWidgets);

    await tester.tap(find.text('Nilai'));
    await tester.pumpAndSettle();

    expect(find.text('88'), findsWidgets);
    expect(find.textContaining('Rata-rata nilai'), findsOneWidget);
    expect(find.text('Terus berlatih.'), findsOneWidget);

    await tester.tap(find.text('Absensi'));
    await tester.pumpAndSettle();

    expect(repository.absensiCalls, 1);
    expect(find.text('Rekap per mata pelajaran'), findsOneWidget);
    expect(find.text('Hadir 50%'), findsOneWidget);

    await tester.tap(find.text('November 2026'));
    await tester.pumpAndSettle();

    expect(find.text('1 catatan kehadiran'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('ortu-100-scroll')),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tanpa keterangan.'), findsOneWidget);
  });
}
