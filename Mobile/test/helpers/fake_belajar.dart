import 'dart:typed_data';

import 'package:projek/siswa/data/belajar_repository.dart';
import 'package:projek/siswa/models/bank_soal_item.dart';
import 'package:projek/siswa/models/materi_item.dart';
import 'package:projek/siswa/models/tugas_item.dart';
import 'package:projek/core/files/berkas_picker.dart';

class FakeBelajarRepository implements BelajarRepository {
  FakeBelajarRepository({
    this.materiItems = const [],
    this.tugasItems = const [],
    this.bankSoalItems = const [],
  });

  List<MateriItem> materiItems;
  List<TugasItem> tugasItems;
  List<BankSoalItem> bankSoalItems;
  Object? materiError;
  Object? tugasError;
  Object? bankSoalError;
  int materiCalls = 0;
  int tugasCalls = 0;
  int bankSoalCalls = 0;
  int kumpulCalls = 0;
  int gantiCalls = 0;
  BerkasTerpilih? lastBerkas;
  int _urutanPengumpulan = 100;

  @override
  Future<List<MateriItem>> materi() async {
    materiCalls++;

    if (materiError != null) {
      throw materiError!;
    }

    return materiItems;
  }

  @override
  Future<List<BankSoalItem>> bankSoal() async {
    bankSoalCalls++;

    if (bankSoalError != null) {
      throw bankSoalError!;
    }

    return bankSoalItems;
  }

  @override
  Future<List<TugasItem>> tugas() async {
    tugasCalls++;

    if (tugasError != null) {
      throw tugasError!;
    }

    return tugasItems;
  }

  @override
  Future<PengumpulanItem> kumpulkan({
    required int tugasId,
    required int siswaId,
    required BerkasTerpilih berkas,
  }) async {
    kumpulCalls++;
    lastBerkas = berkas;

    final item = PengumpulanItem(
      id: _urutanPengumpulan++,
      tugasId: tugasId,
      status: 'dikumpulkan',
      fileName: berkas.nama,
      waktuKumpul: DateTime(2026, 11, 2, 14, 20),
    );

    tugasItems = [
      for (final tugas in tugasItems)
        tugas.id == tugasId ? tugas.denganPengumpulan(item) : tugas,
    ];

    return item;
  }

  @override
  Future<PengumpulanItem> gantiBerkas({
    required int pengumpulanId,
    required BerkasTerpilih berkas,
  }) async {
    gantiCalls++;
    lastBerkas = berkas;

    var tugasId = 0;

    for (final tugas in tugasItems) {
      if (tugas.pengumpulan?.id == pengumpulanId) {
        tugasId = tugas.id;
        break;
      }
    }

    final item = PengumpulanItem(
      id: pengumpulanId,
      tugasId: tugasId,
      status: 'dikumpulkan',
      fileName: berkas.nama,
      waktuKumpul: DateTime(2026, 11, 3, 9, 15),
    );

    tugasItems = [
      for (final tugas in tugasItems)
        tugas.id == tugasId ? tugas.denganPengumpulan(item) : tugas,
    ];

    return item;
  }
}

class FakePemilihBerkas implements PemilihBerkas {
  FakePemilihBerkas({this.berkas});

  BerkasTerpilih? berkas;
  Object? error;
  int calls = 0;

  @override
  Future<BerkasTerpilih?> pilih() async {
    calls++;

    if (error != null) {
      throw error!;
    }

    return berkas;
  }
}

BerkasTerpilih berkasContoh({String nama = 'Jawaban_Raka.pdf'}) {
  return BerkasTerpilih(
    nama: nama,
    bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
  );
}

MateriItem materiItem({
  int id = 1,
  String judul = 'Pengantar Aljabar',
  String? deskripsi = 'Bentuk aljabar, variabel, dan operasi dasar.',
  String mataPelajaran = 'Matematika',
  String guru = 'Drs. Hermawan',
  String? fileName,
  DateTime? createdAt,
}) {
  return MateriItem(
    id: id,
    judul: judul,
    deskripsi: deskripsi,
    mataPelajaran: mataPelajaran,
    guru: guru,
    fileName: fileName,
    createdAt: createdAt ?? DateTime(2026, 11, 2),
  );
}

BankSoalItem bankSoalItem({
  int id = 1,
  String judul = 'Paket Soal SNBT Penalaran Umum',
  String? deskripsi = 'Latihan soal penalaran umum untuk persiapan SNBT.',
  String mataPelajaran = 'Matematika',
  String? guru = 'Drs. Hermawan',
  String? fileName = 'soal-snbt.pdf',
  String? filePath = '/api/uploads/bank-soal/soal-snbt.pdf',
  DateTime? createdAt,
}) {
  return BankSoalItem(
    id: id,
    judul: judul,
    deskripsi: deskripsi,
    mataPelajaran: mataPelajaran,
    guru: guru,
    fileName: fileName,
    filePath: filePath,
    createdAt: createdAt ?? DateTime(2026, 12, 9),
  );
}

TugasItem tugasItem({
  int id = 1,
  String judul = 'Latihan Aljabar',
  String? deskripsi = 'Kerjakan 20 soal operasi aljabar.',
  String mataPelajaran = 'Matematika',
  String guru = 'Drs. Hermawan',
  String? fileName,
  DateTime? deadline,
  PengumpulanItem? pengumpulan,
}) {
  return TugasItem(
    id: id,
    judul: judul,
    deskripsi: deskripsi,
    mataPelajaran: mataPelajaran,
    guru: guru,
    fileName: fileName,
    deadline: deadline ?? DateTime.now().add(const Duration(days: 3)),
    createdAt: DateTime(2026, 11, 2),
    pengumpulan: pengumpulan,
  );
}

PengumpulanItem pengumpulanItem({
  int id = 1,
  int tugasId = 1,
  String status = 'dikumpulkan',
  String? fileName = 'Jawaban_Raka.pdf',
  DateTime? waktuKumpul,
  double? nilai,
  String? catatanGuru,
  String? dinilaiOleh,
}) {
  return PengumpulanItem(
    id: id,
    tugasId: tugasId,
    status: status,
    fileName: fileName,
    waktuKumpul: waktuKumpul ?? DateTime(2026, 11, 2, 14, 20),
    nilai: nilai,
    catatanGuru: catatanGuru,
    dinilaiOleh: dinilaiOleh,
  );
}
