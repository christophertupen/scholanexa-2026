import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kontrak penyimpanan token agar mudah diganti fake saat pengujian.
abstract interface class TokenStore {
  Future<void> save({required String token, required Duration expiresIn});

  Future<String?> readToken();

  Future<DateTime?> readExpiresAt();

  Future<bool> hasValidToken();

  Future<void> clear();
}

/// Penyimpanan token JWT di secure storage perangkat.
///
/// Bila keyring platform tidak tersedia (mis. WSL tanpa Secret Service),
/// penyimpanan otomatis memakai memori sementara agar aplikasi tidak berhenti
/// di splash. Sesi seperti itu hilang saat aplikasi ditutup.
class TokenStorage implements TokenStore {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _tokenKey = 'scholanexa.access_token';
  static const String _expiryKey = 'scholanexa.access_token_expires_at';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memory = {};
  bool _usingMemory = false;

  @override
  Future<void> save({
    required String token,
    required Duration expiresIn,
  }) async {
    final expiresAt = DateTime.now().toUtc().add(expiresIn);

    await _write(_tokenKey, token);
    await _write(_expiryKey, expiresAt.toIso8601String());
  }

  @override
  Future<String?> readToken() => _read(_tokenKey);

  @override
  Future<DateTime?> readExpiresAt() async {
    final raw = await _read(_expiryKey);

    if (raw == null || raw.isEmpty) {
      return null;
    }

    return DateTime.tryParse(raw)?.toUtc();
  }

  @override
  Future<bool> hasValidToken() async {
    final token = await readToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    final expiresAt = await readExpiresAt();

    if (expiresAt == null) {
      // Token lama tanpa metadata kedaluwarsa: biarkan server yang menilai.
      return true;
    }

    return expiresAt.isAfter(
      DateTime.now().toUtc().add(const Duration(seconds: 30)),
    );
  }

  @override
  Future<void> clear() async {
    await _delete(_tokenKey);
    await _delete(_expiryKey);
  }

  Future<String?> _read(String key) async {
    if (_usingMemory) {
      return _memory[key];
    }

    try {
      return await _storage.read(key: key);
    } on PlatformException catch (error) {
      _useMemory(error);
      return _memory[key];
    } on MissingPluginException catch (error) {
      _useMemory(error);
      return _memory[key];
    }
  }

  Future<void> _write(String key, String value) async {
    if (_usingMemory) {
      _memory[key] = value;
      return;
    }

    try {
      await _storage.write(key: key, value: value);
    } on PlatformException catch (error) {
      _useMemory(error);
      _memory[key] = value;
    } on MissingPluginException catch (error) {
      _useMemory(error);
      _memory[key] = value;
    }
  }

  Future<void> _delete(String key) async {
    _memory.remove(key);

    if (_usingMemory) {
      return;
    }

    try {
      await _storage.delete(key: key);
    } on PlatformException catch (error) {
      _useMemory(error);
    } on MissingPluginException catch (error) {
      _useMemory(error);
    }
  }

  void _useMemory(Object error) {
    if (_usingMemory) {
      return;
    }

    _usingMemory = true;
    debugPrint(
      'Secure storage tidak tersedia ($error). '
      'Memakai penyimpanan sementara untuk sesi ini.',
    );
  }
}
