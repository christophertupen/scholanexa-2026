import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';

/// Kredensial hasil autentikasi akun Google di sisi perangkat.
class GoogleAuthCredential {
  const GoogleAuthCredential({
    required this.idToken,
    required this.email,
    this.displayName,
  });

  final String idToken;
  final String email;
  final String? displayName;
}

/// Abstraksi Google Sign-In agar UI dan controller mudah diuji tanpa plugin.
abstract interface class GoogleAuthClient {
  Future<GoogleAuthCredential?> signIn();

  Future<void> signOut();
}

/// Implementasi nyata menggunakan package `google_sign_in`.
class PluginGoogleAuthClient implements GoogleAuthClient {
  PluginGoogleAuthClient({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const ['email', 'profile'],
              serverClientId: AppConfig.googleServerClientId.isNotEmpty
                  ? AppConfig.googleServerClientId
                  : null,
            );

  final GoogleSignIn _googleSignIn;

  @override
  Future<GoogleAuthCredential?> signIn() async {
    final account = await _googleSignIn.signIn();

    if (account == null) {
      return null;
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        message:
            'Token Google tidak tersedia. Pastikan GOOGLE_SERVER_CLIENT_ID '
            'atau konfigurasi OAuth sudah terpasang.',
      );
    }

    return GoogleAuthCredential(
      idToken: idToken,
      email: account.email,
      displayName: account.displayName,
    );
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }
}
