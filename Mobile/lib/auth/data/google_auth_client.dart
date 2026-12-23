import 'package:flutter/services.dart';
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
  PluginGoogleAuthClient({
    GoogleSignIn? googleSignIn,
    Future<String?> Function()? serverClientIdLoader,
  })  : _googleSignIn = googleSignIn,
        _serverClientIdLoader = serverClientIdLoader;

  GoogleSignIn? _googleSignIn;
  final Future<String?> Function()? _serverClientIdLoader;

  Future<String> _resolveServerClientId() async {
    // Nilai build-time tetap diutamakan bila tersedia.
    if (AppConfig.googleServerClientId.isNotEmpty) {
      return AppConfig.googleServerClientId;
    }

    if (_serverClientIdLoader != null) {
      final clientId = await _serverClientIdLoader();

      if (clientId != null && clientId.trim().isNotEmpty) {
        return clientId.trim();
      }

      throw const ApiException(
        message: 'Login Google belum dikonfigurasi pada server. '
            'Isi GOOGLE_CLIENT_IDS di Backend/.env dengan Web Client ID Google.',
      );
    }

    throw const ApiException(
      message: 'Login Google belum dikonfigurasi pada aplikasi. '
          'Jalankan ulang dengan GOOGLE_SERVER_CLIENT_ID yang sesuai.',
    );
  }

  Future<GoogleSignIn> _resolveGoogleSignIn() async {
    final existing = _googleSignIn;

    if (existing != null) {
      return existing;
    }

    final serverClientId = await _resolveServerClientId();
    final client = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: serverClientId,
    );
    _googleSignIn = client;

    return client;
  }

  @override
  Future<GoogleAuthCredential?> signIn() async {
    try {
      final googleSignIn = await _resolveGoogleSignIn();
      final account = await googleSignIn.signIn();

      if (account == null) {
        return null;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          message: 'Token Google tidak tersedia. Pastikan GOOGLE_CLIENT_IDS di '
              'backend dan OAuth Android sudah dikonfigurasi dengan benar.',
        );
      }

      return GoogleAuthCredential(
        idToken: idToken,
        email: account.email,
        displayName: account.displayName,
      );
    } on ApiException {
      rethrow;
    } on PlatformException catch (error) {
      final detail = '${error.code} ${error.message ?? ''}'.toLowerCase();

      if (detail.contains('developer_error') ||
          detail.contains('apiexception: 10')) {
        throw const ApiException(
          message: 'Login Google gagal karena konfigurasi OAuth Android tidak '
              'cocok dengan package atau SHA-1 aplikasi.',
        );
      }

      throw const ApiException(
        message: 'Login Google gagal. Periksa koneksi internet dan konfigurasi '
            'OAuth aplikasi.',
      );
    } catch (error) {
      if (error.toString().contains('ApiException: 10') ||
          error.toString().contains('DEVELOPER_ERROR')) {
        throw const ApiException(
          message: 'Login Google gagal karena konfigurasi OAuth Android tidak '
              'cocok dengan package atau SHA-1 aplikasi.',
        );
      }

      throw const ApiException(
        message: 'Login Google gagal. Periksa koneksi internet lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    final client = _googleSignIn;

    if (client != null) {
      await client.signOut();
    }
  }
}
