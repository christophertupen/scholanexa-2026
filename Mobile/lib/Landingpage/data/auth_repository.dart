import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/auth_session.dart';
import '../models/register_result.dart';
import '../models/user_profile.dart';

/// Kontrak autentikasi agar halaman dapat diuji dengan repository palsu.
abstract interface class AuthRepository {
  Future<AuthSession> login({
    required String email,
    required String password,
  });

  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String nis,
  });

  Future<AuthSession> verifyOtp({
    required String email,
    required String code,
  });

  Future<String> resendOtp({required String email});

  Future<UserProfile> me();

  Future<void> logout();
}

/// Implementasi nyata terhadap FastAPI.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final ApiClient _client;

  static const String _loginPath = '/api/auth/login';
  static const String _registerPath = '/api/auth/register';
  static const String _verifyOtpPath = '/api/auth/verify-otp';
  static const String _resendOtpPath = '/api/auth/resend-otp';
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
  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String nis,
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
