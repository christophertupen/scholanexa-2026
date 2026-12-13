import '../../core/utils/json_value.dart';

/// Role pengguna sesuai kolom `users.role` di backend.
enum UserRole {
  siswa('siswa', 'Siswa'),
  guru('guru', 'Guru'),
  orangTua('orang_tua', 'Orang Tua'),
  admin('admin', 'Admin'),
  akademik('akademik', 'Akademik'),
  unknown('', 'Pengguna');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole parse(String? value) {
    for (final role in values) {
      if (role.value == value) {
        return role;
      }
    }

    return unknown;
  }

  /// Hanya tiga role ini yang boleh memakai aplikasi mobile.
  bool get canUseMobile =>
      this == UserRole.siswa ||
      this == UserRole.guru ||
      this == UserRole.orangTua;

  String get homePath => switch (this) {
        UserRole.siswa => '/siswa',
        UserRole.guru => '/guru',
        UserRole.orangTua => '/orangtua',
        _ => '/login',
      };
}

/// Ringkasan anak untuk akun orang tua (`/api/auth/me`).
class AnakProfil {
  const AnakProfil({
    this.siswaId,
    this.nis,
    this.nama,
    this.kelas,
  });

  final int? siswaId;
  final String? nis;
  final String? nama;
  final String? kelas;

  factory AnakProfil.fromJson(Map<String, dynamic> json) {
    return AnakProfil(
      siswaId: jsonInt(json['siswa_id']),
      nis: jsonString(json['nis']),
      nama: jsonString(json['nama']),
      kelas: jsonString(json['kelas']),
    );
  }

  String get displayName {
    final value = nama;

    if (value != null && value.isNotEmpty) {
      return value;
    }

    return nis ?? 'Anak';
  }
}

/// Profil tambahan yang dikirim `/api/auth/me` sesuai role.
///
/// Satu kelas dipakai untuk semua role agar model tetap sederhana; field yang
/// tidak relevan bernilai `null`.
class UserProfil {
  const UserProfil({
    this.siswaId,
    this.nis,
    this.nama,
    this.kelasId,
    this.kelas,
    this.tingkat,
    this.guruId,
    this.nip,
    this.nomorTelepon,
    this.orangTuaId,
    this.anak = const [],
  });

  final int? siswaId;
  final String? nis;
  final String? nama;
  final int? kelasId;
  final String? kelas;
  final int? tingkat;

  final int? guruId;
  final String? nip;
  final String? nomorTelepon;

  final int? orangTuaId;
  final List<AnakProfil> anak;

  factory UserProfil.fromJson(Map<String, dynamic> json) {
    final children = jsonList(json['anak'])
        .map(jsonMap)
        .whereType<Map<String, dynamic>>()
        .map(AnakProfil.fromJson)
        .toList(growable: false);

    return UserProfil(
      siswaId: jsonInt(json['siswa_id']),
      nis: jsonString(json['nis']),
      nama: jsonString(json['nama']),
      kelasId: jsonInt(json['kelas_id']),
      kelas: jsonString(json['kelas']),
      tingkat: jsonInt(json['tingkat']),
      guruId: jsonInt(json['guru_id']),
      nip: jsonString(json['nip']),
      nomorTelepon: jsonString(json['nomor_telepon']),
      orangTuaId: jsonInt(json['orang_tua_id']),
      anak: children,
    );
  }
}

/// Data pengguna dari respons login/OTP (`user`) atau `GET /api/auth/me`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.emailVerifiedAt,
    this.role = UserRole.unknown,
    this.isActive = false,
    this.lastLoginAt,
    this.theme,
    this.themeColor,
    this.profil,
  });

  final int id;
  final String name;
  final String email;
  final String? avatarUrl;
  final DateTime? emailVerifiedAt;
  final UserRole role;
  final bool isActive;
  final DateTime? lastLoginAt;
  final String? theme;
  final String? themeColor;
  final UserProfil? profil;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawProfil = jsonMap(json['profil']);

    return UserProfile(
      id: jsonInt(json['id']) ?? 0,
      name: jsonString(json['name']) ?? '',
      email: jsonString(json['email']) ?? '',
      avatarUrl: jsonString(json['avatar_url']),
      emailVerifiedAt: jsonDateTime(json['email_verified_at']),
      role: UserRole.parse(jsonString(json['role'])),
      isActive: jsonBool(json['is_active']) ?? false,
      lastLoginAt: jsonDateTime(json['last_login_at']),
      theme: jsonString(json['theme']),
      themeColor: jsonString(json['theme_color']),
      profil: rawProfil == null ? null : UserProfil.fromJson(rawProfil),
    );
  }

  /// Nama dari tabel profil (mis. `siswa.nama`) bila ada.
  String get displayName {
    final profileName = profil?.nama;

    if (profileName != null && profileName.isNotEmpty) {
      return profileName;
    }

    return name;
  }

  String? get nis => profil?.nis;
  String? get nip => profil?.nip;
  String? get kelas => profil?.kelas;
  List<AnakProfil> get anak => profil?.anak ?? const [];

  /// Inisial untuk header/avatar.
  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
