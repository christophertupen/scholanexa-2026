import '../../core/utils/json_value.dart';

/// Nama bulan untuk menampilkan periode tagihan (`2026-11`).
const List<String> _namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Satu tagihan sekolah milik anak.
class TagihanItem {
  const TagihanItem({
    required this.id,
    required this.siswaId,
    required this.jenis,
    required this.nominal,
    required this.status,
    this.periode,
    this.jatuhTempo,
    this.paidAt,
    this.siswaNama = 'Siswa',
    this.siswaKelas = '',
    this.nis,
    this.createdAt,
    this.transaksi = const [],
  });

  final int id;
  final int siswaId;
  final String jenis;
  final String? periode;
  final int nominal;
  final DateTime? jatuhTempo;
  final String status;
  final DateTime? paidAt;
  final String siswaNama;
  final String siswaKelas;
  final String? nis;
  final DateTime? createdAt;
  final List<TransaksiPembayaranItem> transaksi;

  bool get lunas => status == 'lunas';

  bool get terlambat {
    if (lunas || jatuhTempo == null) {
      return false;
    }

    final sekarang = DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);

    return jatuhTempo!.isBefore(hariIni);
  }

  /// Judul ramah dibaca, mis. `SPP November 2026` atau `Seragam`.
  String get judul {
    final label = switch (jenis) {
      'spp' => 'SPP',
      'buku' => 'Buku Paket',
      'seragam' => 'Seragam',
      _ => jenis
          .split('_')
          .map((bagian) => bagian.isEmpty
              ? bagian
              : bagian[0].toUpperCase() + bagian.substring(1))
          .join(' '),
    };
    final labelPeriode = periodeLabel;

    return labelPeriode == null ? label : '$label $labelPeriode';
  }

  String? get periodeLabel {
    final raw = periode;

    if (raw == null || raw.isEmpty) {
      return null;
    }

    final bagian = raw.split('-');

    if (bagian.length < 2) {
      return raw;
    }

    final bulan = int.tryParse(bagian[1]);

    if (bulan == null || bulan < 1 || bulan > 12) {
      return raw;
    }

    return '${_namaBulan[bulan - 1]} ${bagian[0]}';
  }

  /// Kode tampilan yang stabil sebelum transaksi Midtrans dibuat.
  String get kode {
    final tahun = createdAt?.year ?? DateTime.now().year;

    return 'INV-$tahun-${id.toString().padLeft(4, '0')}';
  }

  /// Transaksi pending terbaru yang masih bisa dilanjutkan.
  TransaksiPembayaranItem? get transaksiBerjalan {
    for (final item in transaksi) {
      if (item.pending && (item.redirectUrl?.isNotEmpty ?? false)) {
        return item;
      }
    }

    return null;
  }

  factory TagihanItem.fromJson(Map<String, dynamic> json) {
    final siswa = jsonMap(json['siswa']);
    final kelas = jsonMap(siswa?['kelas']);

    return TagihanItem(
      id: jsonInt(json['id']) ?? 0,
      siswaId: jsonInt(json['siswa_id']) ?? 0,
      jenis: jsonString(json['jenis']) ?? 'Tagihan',
      periode: jsonString(json['periode']),
      nominal: jsonInt(json['nominal']) ?? 0,
      jatuhTempo: jsonDateTime(json['jatuh_tempo']),
      status: jsonString(json['status']) ?? 'belum',
      paidAt: jsonDateTime(json['paid_at']),
      siswaNama: jsonString(siswa?['nama']) ?? 'Siswa',
      siswaKelas: jsonString(kelas?['nama_kelas']) ?? '',
      nis: jsonString(siswa?['nis']),
      createdAt: jsonDateTime(json['created_at']),
      transaksi: jsonList(json['transaksiPembayaran'])
          .whereType<Map>()
          .map((row) => TransaksiPembayaranItem.fromJson(
                Map<String, dynamic>.from(row),
              ))
          .toList(growable: false),
    );
  }
}

/// Satu transaksi pembayaran (satu sesi Midtrans dapat mencakup banyak tagihan).
class TransaksiPembayaranItem {
  const TransaksiPembayaranItem({
    required this.id,
    required this.orderId,
    required this.grossAmount,
    required this.tagihanIds,
    this.paymentType,
    this.status = 'pending',
    this.redirectUrl,
    this.paidAt,
    this.createdAt,
    this.expiredAt,
  });

  final int id;
  final String orderId;
  final int grossAmount;
  final List<int> tagihanIds;
  final String? paymentType;
  final String status;
  final String? redirectUrl;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final DateTime? expiredAt;

  bool get lunas => status == 'settlement' || status == 'capture';

  bool get pending => status == 'pending';

  bool get gagal =>
      status == 'deny' ||
      status == 'cancel' ||
      status == 'failure' ||
      status == 'expire';

  String get statusLabel => switch (status) {
        'settlement' || 'capture' => 'Lunas',
        'pending' => 'Menunggu',
        'deny' => 'Ditolak',
        'cancel' => 'Dibatalkan',
        'expire' => 'Kedaluwarsa',
        'failure' => 'Gagal',
        _ => status,
      };

  /// Label metode pembayaran dari Midtrans.
  String get metodeLabel {
    final tipe = paymentType;

    if (tipe == null || tipe.isEmpty) {
      return 'Belum dipilih';
    }

    final normal = tipe.toLowerCase();

    if (normal.contains('bank_transfer') ||
        normal.contains('echannel') ||
        normal.contains('va')) {
      return 'Virtual Account';
    }

    if (normal.contains('qris')) {
      return 'QRIS';
    }

    if (normal.contains('gopay') ||
        normal.contains('shopeepay') ||
        normal.contains('dana') ||
        normal.contains('ovo')) {
      return 'E-Wallet';
    }

    if (normal.contains('credit_card')) {
      return 'Kartu Kredit';
    }

    return tipe
        .split('_')
        .map((bagian) => bagian.isEmpty
            ? bagian
            : bagian[0].toUpperCase() + bagian.substring(1))
        .join(' ');
  }

  factory TransaksiPembayaranItem.fromJson(Map<String, dynamic> json) {
    final ids = jsonList(json['tagihan_ids'])
        .map(jsonInt)
        .whereType<int>()
        .toList(growable: false);

    return TransaksiPembayaranItem(
      id: jsonInt(json['id']) ?? 0,
      orderId: jsonString(json['order_id']) ?? '',
      grossAmount: jsonInt(json['gross_amount']) ?? 0,
      tagihanIds: ids.isEmpty ? [jsonInt(json['tagihan_id']) ?? 0] : ids,
      paymentType: jsonString(json['payment_type']),
      status: jsonString(json['transaction_status']) ?? 'pending',
      redirectUrl: jsonString(json['snap_redirect_url']),
      paidAt: jsonDateTime(json['paid_at']),
      createdAt: jsonDateTime(json['created_at']),
      expiredAt: jsonDateTime(json['expired_at']),
    );
  }
}

/// Hasil pembuatan sesi pembayaran Midtrans.
class HasilCheckout {
  const HasilCheckout({
    required this.orderId,
    required this.redirectUrl,
    required this.grossAmount,
    required this.tagihanIds,
    this.transaksiId,
  });

  final String orderId;
  final String redirectUrl;
  final int grossAmount;
  final List<int> tagihanIds;
  final int? transaksiId;

  factory HasilCheckout.fromJson(Map<String, dynamic> json) {
    final ids = jsonList(json['tagihan_ids'])
        .map(jsonInt)
        .whereType<int>()
        .toList(growable: false);

    return HasilCheckout(
      orderId: jsonString(json['order_id']) ?? '',
      redirectUrl: jsonString(json['snap_redirect_url']) ?? '',
      grossAmount: jsonInt(json['gross_amount']) ?? 0,
      tagihanIds: ids,
      transaksiId: jsonInt(json['id']),
    );
  }
}
