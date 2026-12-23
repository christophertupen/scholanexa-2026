abstract final class Validators {
  static final RegExp _emailPattern = RegExp(
    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
  );

  static String? required(String? value, {String label = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }

    return null;
  }

  static String? email(String? value) {
    final requiredError = required(value, label: 'Email');

    if (requiredError != null) {
      return requiredError;
    }

    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Format email tidak valid.';
    }

    return null;
  }

  static String? password(String? value) {
    final requiredError = required(value, label: 'Password');

    if (requiredError != null) {
      return requiredError;
    }

    if (value!.length < 8) {
      return 'Password minimal 8 karakter.';
    }

    return null;
  }

  static String? passwordConfirmation(String? value, String password) {
    final requiredError = required(value, label: 'Konfirmasi password');

    if (requiredError != null) {
      return requiredError;
    }

    if (value != password) {
      return 'Konfirmasi password tidak cocok.';
    }

    return null;
  }

  static String? name(String? value) {
    final requiredError = required(value, label: 'Nama');

    if (requiredError != null) {
      return requiredError;
    }

    if (value!.trim().length > 255) {
      return 'Nama maksimal 255 karakter.';
    }

    return null;
  }

  static String? nis(String? value) {
    final requiredError = required(value, label: 'NIS');

    if (requiredError != null) {
      return requiredError;
    }

    if (value!.trim().length > 20) {
      return 'NIS maksimal 20 karakter.';
    }

    return null;
  }

  static String? phone(String? value) {
    final requiredError = required(value, label: 'Nomor telepon');

    if (requiredError != null) {
      return requiredError;
    }

    final trimmed = value!.trim();

    if (!RegExp(r'^\+?[0-9]{8,20}$').hasMatch(trimmed)) {
      return 'Format nomor telepon tidak valid.';
    }

    return null;
  }

  static String? address(String? value) {
    final requiredError = required(value, label: 'Alamat');

    if (requiredError != null) {
      return requiredError;
    }

    if (value!.trim().length > 1000) {
      return 'Alamat maksimal 1000 karakter.';
    }

    return null;
  }
}
