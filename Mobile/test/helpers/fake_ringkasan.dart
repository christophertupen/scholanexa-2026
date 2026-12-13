import 'package:projek/siswa/data/nilai_repository.dart';
import 'package:projek/siswa/data/tugas_repository.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';
import 'package:projek/siswa/models/tugas_ringkasan.dart';

class FakeTugasRepository implements TugasRepository {
  FakeTugasRepository({
    this.data = const TugasRingkasan(total: 0, terkumpul: 0),
  });

  TugasRingkasan data;
  Object? error;
  int calls = 0;

  @override
  Future<TugasRingkasan> ringkasan() async {
    calls++;

    if (error != null) {
      throw error!;
    }

    return data;
  }
}

class FakeNilaiRepository implements NilaiRepository {
  FakeNilaiRepository({this.items = const []});

  List<NilaiSemesterItem> items;
  Object? error;
  int calls = 0;

  @override
  Future<List<NilaiSemesterItem>> daftar() async {
    calls++;

    if (error != null) {
      throw error!;
    }

    return items;
  }
}

NilaiSemesterItem nilaiItem({
  int id = 1,
  String semester = 'ganjil',
  String mataPelajaran = 'Matematika Wajib',
  double? nilai,
  String? statusLulus,
  String? catatanGuru,
}) {
  return NilaiSemesterItem(
    id: id,
    semester: semester,
    mataPelajaran: mataPelajaran,
    nilai: nilai,
    statusLulus: statusLulus,
    catatanGuru: catatanGuru,
  );
}
