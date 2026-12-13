import '../../core/utils/json_value.dart';

/// Respons `POST /api/auth/register`.
class RegisterResult {
  const RegisterResult({
    required this.email,
    required this.otpExpiresIn,
    required this.message,
    required this.emailSent,
  });

  final String email;

  /// Masa berlaku OTP dalam detik (backend: 300 detik).
  final int otpExpiresIn;
  final String message;
  final bool emailSent;

  factory RegisterResult.fromJson(Map<String, dynamic> json) {
    return RegisterResult(
      email: jsonString(json['email']) ?? '',
      otpExpiresIn: jsonInt(json['otp_expires_in']) ?? 300,
      message:
          jsonString(json['message']) ?? 'Registrasi berhasil. Verifikasi OTP.',
      emailSent: jsonBool(json['email_sent']) ?? false,
    );
  }
}
