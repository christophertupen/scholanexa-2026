import '../../core/utils/json_value.dart';
import '../../shared/models/user_profile.dart';

/// Respons `POST /api/auth/login` dan `POST /api/auth/verify-otp`.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresIn,
    required this.user,
    this.tokenType = 'bearer',
  });

  final String accessToken;
  final String tokenType;

  /// Masa berlaku token dalam detik.
  final int expiresIn;
  final UserProfile user;

  Duration get expiresInDuration => Duration(seconds: expiresIn);

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final token = jsonString(json['access_token']);
    final rawUser = jsonMap(json['user']);

    if (token == null || token.isEmpty || rawUser == null) {
      throw const FormatException('Respons autentikasi tidak valid.');
    }

    return AuthSession(
      accessToken: token,
      tokenType: jsonString(json['token_type']) ?? 'bearer',
      expiresIn: jsonInt(json['expires_in']) ?? 3600,
      user: UserProfile.fromJson(rawUser),
    );
  }
}
