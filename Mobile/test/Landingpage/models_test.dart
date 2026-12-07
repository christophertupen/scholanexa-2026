import 'package:flutter_test/flutter_test.dart';
import 'package:projek/Landingpage/models/auth_session.dart';
import 'package:projek/Landingpage/models/register_result.dart';
import 'package:projek/Landingpage/models/user_profile.dart';

void main() {
  group('AuthSession.fromJson', () {
    test('membaca token dan user dari respons login', () {
      final session = AuthSession.fromJson({
        'access_token': 'jwt-token',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 1,
          'name': 'Raka Pratama',
          'email': 'siswa1@scholanexa.test',
          'role': 'siswa',
          'is_active': true,
          'email_verified_at': '2026-01-01T00:00:00.000Z',
        },
      });

      expect(session.accessToken, 'jwt-token');
      expect(session.tokenType, 'bearer');
      expect(session.expiresInDuration, const Duration(hours: 1));
      expect(session.user.role, UserRole.siswa);
      expect(session.user.email, 'siswa1@scholanexa.test');
      expect(session.user.isActive, isTrue);
    });

    test('menolak respons tanpa token/user', () {
      expect(
        () => AuthSession.fromJson({'access_token': '', 'user': null}),
        throwsFormatException,
      );
    });
  });

  group('UserProfile.fromJson', () {
    test('membaca profil siswa dari /api/auth/me', () {
      final user = UserProfile.fromJson({
        'id': 1,
        'name': 'Raka Pratama',
        'email': 'siswa1@scholanexa.test',
        'role': 'siswa',
        'is_active': true,
        'profil': {
          'siswa_id': 10,
          'nis': '2026001',
          'nama': 'Raka Pratama',
          'kelas_id': 3,
          'kelas': 'XII IPA 1',
          'tingkat': 12,
        },
      });

      expect(user.displayName, 'Raka Pratama');
      expect(user.nis, '2026001');
      expect(user.kelas, 'XII IPA 1');
      expect(user.profil?.tingkat, 12);
      expect(user.role.canUseMobile, isTrue);
      expect(user.role.homePath, '/siswa');
    });

    test('membaca profil guru', () {
      final user = UserProfile.fromJson({
        'id': 2,
        'name': 'Ratna Wulandari',
        'email': 'guru1@scholanexa.test',
        'role': 'guru',
        'profil': {
          'guru_id': 20,
          'nip': '198701012010012001',
          'nama': 'Ratna Wulandari',
          'nomor_telepon': '081234567890',
        },
      });

      expect(user.nip, '198701012010012001');
      expect(user.profil?.nomorTelepon, '081234567890');
      expect(user.role.homePath, '/guru');
    });

    test('membaca daftar anak pada profil orang tua', () {
      final user = UserProfile.fromJson({
        'id': 3,
        'name': 'Budi Santoso',
        'email': 'orangtua1@scholanexa.test',
        'role': 'orang_tua',
        'profil': {
          'orang_tua_id': 30,
          'nama': 'Budi Santoso',
          'anak': [
            {
              'siswa_id': 10,
              'nis': '2026001',
              'nama': 'Raka Pratama',
              'kelas': 'XII IPA 1',
            },
            {
              'siswa_id': 11,
              'nis': '2026002',
              'nama': 'Sinta Pratama',
              'kelas': 'X IPA 2',
            },
          ],
        },
      });

      expect(user.anak, hasLength(2));
      expect(user.anak.first.displayName, 'Raka Pratama');
      expect(user.anak.last.kelas, 'X IPA 2');
      expect(user.role.homePath, '/orangtua');
    });

    test('role admin tidak boleh memakai aplikasi mobile', () {
      final user = UserProfile.fromJson({
        'id': 9,
        'name': 'Admin',
        'email': 'admin@scholanexa.test',
        'role': 'admin',
      });

      expect(user.role, UserRole.admin);
      expect(user.role.canUseMobile, isFalse);
      expect(user.role.homePath, '/login');
    });

    test('inisial diambil dari nama depan dan belakang', () {
      final user = UserProfile.fromJson({
        'id': 1,
        'name': 'Raka Pratama',
        'email': 'siswa1@scholanexa.test',
        'role': 'siswa',
      });

      expect(user.initials, 'RP');
    });
  });

  group('RegisterResult.fromJson', () {
    test('membaca hasil registrasi', () {
      final result = RegisterResult.fromJson({
        'email': 'siswa2@scholanexa.test',
        'otp_expires_in': 300,
        'message': 'Registrasi berhasil.',
        'email_sent': true,
      });

      expect(result.email, 'siswa2@scholanexa.test');
      expect(result.otpExpiresIn, 300);
      expect(result.emailSent, isTrue);
      expect(result.message, 'Registrasi berhasil.');
    });
  });
}
