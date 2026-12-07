import 'package:flutter_test/flutter_test.dart';
import 'package:projek/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('menolak kosong', () {
      expect(Validators.email(''), 'Email wajib diisi.');
      expect(Validators.email(null), 'Email wajib diisi.');
    });

    test('menolak format salah', () {
      expect(Validators.email('bukan-email'), 'Format email tidak valid.');
      expect(Validators.email('a@b'), 'Format email tidak valid.');
    });

    test('menerima email valid', () {
      expect(Validators.email('siswa1@scholanexa.test'), isNull);
      expect(Validators.email('  guru1@scholanexa.test  '), isNull);
    });
  });

  group('Validators.password', () {
    test('menolak kurang dari 8 karakter', () {
      expect(Validators.password('1234567'), 'Password minimal 8 karakter.');
    });

    test('menerima 8 karakter atau lebih', () {
      expect(Validators.password('password'), isNull);
    });
  });

  group('Validators.passwordConfirmation', () {
    test('menolak konfirmasi berbeda', () {
      expect(
        Validators.passwordConfirmation('password2', 'password'),
        'Konfirmasi password tidak cocok.',
      );
    });

    test('menerima konfirmasi sama', () {
      expect(Validators.passwordConfirmation('password', 'password'), isNull);
    });
  });

  group('Validators.nis', () {
    test('menolak kosong', () {
      expect(Validators.nis('  '), 'NIS wajib diisi.');
    });

    test('menolak lebih dari 20 karakter', () {
      expect(
          Validators.nis('123456789012345678901'), 'NIS maksimal 20 karakter.');
    });

    test('menerima NIS wajar', () {
      expect(Validators.nis('2026001'), isNull);
    });
  });
}
