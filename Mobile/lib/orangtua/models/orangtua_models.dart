import '../../core/utils/json_value.dart';

/// Ringkasan anak yang tertaut aktif ke akun orang tua.
class AnakOrtu {
  const AnakOrtu({
    required this.siswaId,
    required this.nis,
    required this.nama,
    this.kelas,
  });

  final int siswaId;
  final String nis;
  final String nama;
  final String? kelas;

  factory AnakOrtu.fromGraphql(Map<String, dynamic> json) {
    final kelas = jsonMap(json['kelas']);

    return AnakOrtu(
      siswaId: jsonInt(json['siswaId']) ?? 0,
      nis: jsonString(json['nis']) ?? '',
      nama: jsonString(json['nama']) ?? 'Anak',
      kelas: jsonString(kelas?['namaKelas']),
    );
  }
}

/// Profil orang tua beserta daftar anak aktif.
class ProfilOrtu {
  const ProfilOrtu({
    required this.orangTuaId,
    required this.nama,
    required this.anak,
  });

  final int orangTuaId;
  final String nama;
  final List<AnakOrtu> anak;

  factory ProfilOrtu.fromGraphql(Map<String, dynamic> json) {
    return ProfilOrtu(
      orangTuaId: jsonInt(json['orangTuaId']) ?? 0,
      nama: jsonString(json['nama']) ?? 'Orang Tua',
      anak: jsonList(json['anak'])
          .whereType<Map>()
          .map((row) => AnakOrtu.fromGraphql(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }
}

/// Konfigurasi pembayaran dari backend.
///
/// `clientKey` adalah kunci publik Midtrans (aman di sisi klien). Server key
/// tidak pernah dikirim ke aplikasi; pembuatan transaksi selalu lewat backend.
class KonfigurasiPembayaran {
  const KonfigurasiPembayaran({
    this.enabled = false,
    this.clientKey = '',
    this.isProduction = false,
    this.finishRedirectUrl = '',
  });

  final bool enabled;
  final String clientKey;
  final bool isProduction;
  final String finishRedirectUrl;

  factory KonfigurasiPembayaran.fromJson(Map<String, dynamic> json) {
    return KonfigurasiPembayaran(
      enabled: json['enabled'] == true,
      clientKey: jsonString(json['client_key']) ?? '',
      isProduction: json['is_production'] == true,
      finishRedirectUrl: jsonString(json['finish_redirect_url']) ?? '',
    );
  }
}
