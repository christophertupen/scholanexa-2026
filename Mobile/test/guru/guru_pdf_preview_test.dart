import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projek/auth/state/providers.dart';
import 'package:projek/core/files/berkas_pengambil.dart';
import 'package:projek/core/files/pratinjau_pdf_page.dart';
import 'package:projek/core/network/api_client.dart';
import 'package:projek/core/network/api_exception.dart';

class _FakePengambilBerkas implements PengambilBerkas {
  _FakePengambilBerkas({this.bytes, this.error});

  final Uint8List? bytes;
  final Object? error;

  @override
  Future<BerkasUnduhan> ambil(String path) async {
    final galat = error;

    if (galat != null) {
      throw galat;
    }

    return BerkasUnduhan(bytes: bytes ?? Uint8List(0), nama: 'snbt-1.pdf');
  }
}

Widget _app(PengambilBerkas pengambil) {
  return ProviderScope(
    overrides: [pengambilBerkasProvider.overrideWithValue(pengambil)],
    child: MaterialApp(
      home: PratinjauPdfPage(
        path: '/uploads/bank-soal/snbt-1.pdf',
        judul: 'Paket SNBT 1',
        namaBerkas: 'snbt-1.pdf',
        pembuatPratinjau: (context, bytes) => Center(
          child: Text('PDF dirender: ${bytes.length} byte'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('mengunduh lalu menampilkan pratinjau PDF', (tester) async {
    final pengambil = _FakePengambilBerkas(
      bytes: Uint8List.fromList(List<int>.generate(64, (index) => index)),
    );

    await tester.pumpWidget(_app(pengambil));
    await tester.pumpAndSettle();

    expect(find.text('Paket SNBT 1'), findsOneWidget);
    expect(find.text('snbt-1.pdf'), findsOneWidget);
    expect(find.text('PDF dirender: 64 byte'), findsOneWidget);
  });

  testWidgets('menampilkan galat dan tombol coba lagi saat unduhan gagal',
      (tester) async {
    final pengambil = _FakePengambilBerkas(
      error: const ApiException(message: 'Berkas bank soal tidak ditemukan.'),
    );

    await tester.pumpWidget(_app(pengambil));
    await tester.pumpAndSettle();

    expect(find.text('PDF belum dapat ditampilkan'), findsOneWidget);
    expect(find.text('Berkas bank soal tidak ditemukan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Buka dengan aplikasi PDF'), findsOneWidget);
  });
}
