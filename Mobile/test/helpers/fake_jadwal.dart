import 'package:projek/siswa/data/jadwal_repository.dart';
import 'package:projek/shared/models/jadwal_item.dart';

class FakeJadwalRepository implements JadwalRepository {
  FakeJadwalRepository({this.items = const []});

  List<JadwalItem> items;
  Object? error;
  int calls = 0;
  String? lastHari;

  @override
  Future<List<JadwalItem>> untukHari(String hari) async {
    calls++;
    lastHari = hari;

    if (error != null) {
      throw error!;
    }

    return items;
  }
}

JadwalItem jadwalItem({
  int id = 1,
  String hari = 'senin',
  String jamMulai = '07:30',
  String jamSelesai = '09:00',
  String? ruang = 'R. 204',
  String mataPelajaran = 'Matematika Wajib',
  String guru = 'Drs. Hermawan',
}) {
  return JadwalItem(
    id: id,
    hari: hari,
    jamMulai: jamMulai,
    jamSelesai: jamSelesai,
    ruang: ruang,
    mataPelajaran: mataPelajaran,
    guru: guru,
  );
}
