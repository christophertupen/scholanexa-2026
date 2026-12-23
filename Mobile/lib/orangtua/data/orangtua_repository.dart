import '../../core/utils/json_value.dart';
import '../../shared/models/jadwal_item.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../../shared/absensi/absensi_item.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/api_pagination.dart';
import '../../core/network/gql_client.dart';
import '../models/orangtua_models.dart';
import '../../shared/models/tagihan_item.dart';

/// Kontrak data Orang Tua agar halaman mudah diuji.
abstract interface class OrtuRepository {
  Future<ProfilOrtu> profil();

  Future<List<JadwalItem>> jadwal(int siswaId, {String? hari});

  Future<List<NilaiSemesterItem>> nilai(int siswaId);

  Future<List<AbsensiItem>> absensi(int siswaId);

  Future<List<TagihanItem>> tagihan();

  Future<KonfigurasiPembayaran> konfigurasiPembayaran();

  Future<HasilCheckout> checkout(List<int> tagihanIds);
}

/// Implementasi GraphQL untuk profil/jadwal dan REST untuk nilai.
class ApiOrtuRepository implements OrtuRepository {
  ApiOrtuRepository(this._api, this._gql);

  final ApiClient _api;
  final GqlClient _gql;

  static const String _profilQuery = r'''
query ProfilOrangTua {
  me {
    orangTua {
      orangTuaId
      nama
      anak {
        siswaId
        nis
        nama
        kelas { id namaKelas tingkat }
      }
    }
  }
}
''';

  static const String _jadwalQuery = r'''
query JadwalAnak($siswaId: Int!, $hari: String) {
  jadwal(siswaId: $siswaId, hari: $hari) {
    id
    hari
    jamMulai
    jamSelesai
    ruang
    mataPelajaran { namaMapel }
    guru { nama }
  }
}
''';

  @override
  Future<ProfilOrtu> profil() async {
    final data = await _gql.query(_profilQuery);
    final me = jsonMap(data['me']);
    final ortu = jsonMap(me?['orangTua']);

    if (ortu == null) {
      throw const ApiException(message: 'Profil orang tua tidak ditemukan.');
    }

    return ProfilOrtu.fromGraphql(ortu);
  }

  @override
  Future<List<JadwalItem>> jadwal(int siswaId, {String? hari}) async {
    final data = await _gql.query(
      _jadwalQuery,
      variables: {
        'siswaId': siswaId,
        if (hari != null) 'hari': hari,
      },
    );

    return jsonList(data['jadwal'])
        .whereType<Map>()
        .map((row) => JadwalItem.fromGraphql(
              Map<String, dynamic>.from(row),
            ))
        .toList(growable: false);
  }

  @override
  Future<List<NilaiSemesterItem>> nilai(int siswaId) async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/nilai-semester',
      query: {'siswa_id': siswaId},
    );

    return rows.map(NilaiSemesterItem.fromJson).toList(growable: false);
  }

  @override
  Future<List<AbsensiItem>> absensi(int siswaId) async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/absensi',
      query: {'siswa_id': siswaId},
      batasHalaman: 100,
    );

    return rows.map(AbsensiItem.fromJson).toList(growable: false);
  }

  @override
  Future<List<TagihanItem>> tagihan() async {
    final rows = await muatSemuaHalaman(
      _api,
      '/api/tagihan',
      batasHalaman: 50,
    );

    return rows.map(TagihanItem.fromJson).toList(growable: false);
  }

  @override
  Future<KonfigurasiPembayaran> konfigurasiPembayaran() async {
    final body = await _api.getJson('/api/pembayaran/config');

    return KonfigurasiPembayaran.fromJson(body);
  }

  @override
  Future<HasilCheckout> checkout(List<int> tagihanIds) async {
    final body = await _api.postJson(
      '/api/pembayaran/checkout',
      data: {'tagihan_ids': tagihanIds},
    );

    return HasilCheckout.fromJson(body);
  }
}
