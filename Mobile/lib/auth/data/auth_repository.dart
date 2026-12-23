import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/auth_session.dart';
import '../models/register_result.dart';
import '../../shared/models/user_profile.dart';

/// Kontrak autentikasi agar halaman dapat diuji dengan repository palsu.
abstract interface class AuthRepository {
  Future<AuthSession> login({
    required String email,
    required String password,
  });

  Future<AuthSession> loginWithGoogle({
    required String idToken,
    UserRole? role,
    String? nis,
  });

  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String nis,
    required String nomorTelepon,
    String? alamat,
  });

  Future<AuthSession> verifyOtp({
    required String email,
    required String code,
  });

  Future<String> resendOtp({required String email});

  Future<String> requestPasswordReset({required String email});

  Future<String> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  });

  Future<String> requestEmailChange({required String email});

  Future<UserProfile> verifyEmailChange({
    required String email,
    required String code,
  });

  Future<UserProfile> me();

  Future<void> logout();
}

/// Implementasi nyata terhadap FastAPI.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final ApiClient _client;

  static const String _loginPath = '/api/auth/login';
  static const String _googleLoginPath = '/api/auth/google';
  static const String _registerPath = '/api/auth/register';
  static const String _verifyOtpPath = '/api/auth/verify-otp';
  static const String _resendOtpPath = '/api/auth/resend-otp';
  static const String _forgotPasswordPath = '/api/auth/forgot-password';
  static const String _resetPasswordPath = '/api/auth/reset-password';
  static const String _changeEmailRequestPath =
      '/api/auth/change-email/request';
  static const String _changeEmailVerifyPath = '/api/auth/change-email/verify';
  static const String _mePath = '/api/auth/me';
  static const String _logoutPath = '/api/auth/logout';

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _client.postJson(
      _loginPath,
      data: {
        'email': email.trim(),
        'password': password,
      },
    );

    return _parseSession(data);
  }

  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    UserRole? role,
    String? nis,
  }) async {
    if (role != null && role != UserRole.siswa && role != UserRole.orangTua) {
      throw ArgumentError.value(
        role,
        'role',
        'Login Google hanya tersedia untuk siswa atau orang tua.',
      );
    }

    final trimmedNis = nis?.trim();
    final data = await _client.postJson(
      _googleLoginPath,
      data: {
        'id_token': idToken,
        if (role != null) 'role': role.value,
        if (trimmedNis != null && trimmedNis.isNotEmpty) 'nis': trimmedNis,
      },
    );

    final session = _parseSession(data);

    if (session.user.role != UserRole.siswa &&
        session.user.role != UserRole.orangTua) {
      throw const ApiException(
        message: 'Login Google hanya tersedia untuk akun Siswa dan Orang Tua.',
      );
    }

    return session;
  }

  @override
  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String nis,
    required String nomorTelepon,
    String? alamat,
  }) async {
    if (role != UserRole.siswa && role != UserRole.orangTua) {
      throw ArgumentError.value(
        role,
        'role',
        'Registrasi publik hanya untuk siswa atau orang tua.',
      );
    }

    final data = await _client.postJson(
      _registerPath,
      data: {
        'role': role.value,
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'nis': nis.trim(),
        'nomor_telepon': nomorTelepon.trim(),
        if (alamat != null && alamat.trim().isNotEmpty) 'alamat': alamat.trim(),
      },
    );

    return RegisterResult.fromJson(data);
  }

  @override
  Future<AuthSession> verifyOtp({
    required String email,
    required String code,
  }) async {
    final data = await _client.postJson(
      _verifyOtpPath,
      data: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );

    return _parseSession(data);
  }

  @override
  Future<String> resendOtp({required String email}) async {
    final data = await _client.postJson(
      _resendOtpPath,
      data: {'email': email.trim()},
    );

    final message = data['message'];

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return 'Jika email terdaftar dan belum terverifikasi, kode OTP baru telah dikirim.';
  }

  @override
  Future<String> requestPasswordReset({required String email}) async {
    final data = await _client.postJson(
      _forgotPasswordPath,
      data: {'email': email.trim()},
    );

    final message = data['message'];

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return 'Jika email terdaftar, kode pengaturan ulang kata sandi telah dikirim.';
  }

  @override
  Future<String> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    final data = await _client.postJson(
      _resetPasswordPath,
      data: {
        'email': email.trim(),
        'code': code.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final message = data['message'];

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return 'Kata sandi berhasil diperbarui. Silakan masuk dengan kata sandi baru.';
  }

  @override
  Future<String> requestEmailChange({required String email}) async {
    final data = await _client.postJson(
      _changeEmailRequestPath,
      data: {'email': email.trim()},
    );

    final message = data['message'];

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return 'Kode OTP telah dikirim ke email baru Anda.';
  }

  @override
  Future<UserProfile> verifyEmailChange({
    required String email,
    required String code,
  }) async {
    final data = await _client.postJson(
      _changeEmailVerifyPath,
      data: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );

    final rawUser = data['user'];

    if (rawUser is Map) {
      return UserProfile.fromJson(Map<String, dynamic>.from(rawUser));
    }

    throw const ApiException(message: 'Respons verifikasi email tidak valid.');
  }

  @override
  Future<UserProfile> me() async {
    final data = await _client.getJson(_mePath);

    return UserProfile.fromJson(data);
  }

  @override
  Future<void> logout() async {
    await _client.postJson(_logoutPath);
  }

  AuthSession _parseSession(Map<String, dynamic> data) {
    try {
      return AuthSession.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(message: error.message.toString());
    }
  }
}
