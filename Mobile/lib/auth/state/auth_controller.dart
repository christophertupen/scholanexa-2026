import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../data/google_auth_client.dart';
import '../models/auth_session.dart';
import '../models/register_result.dart';
import '../../shared/models/user_profile.dart';
import 'auth_state.dart';

/// Mengatur sesi global: bootstrap, login, OTP, logout, dan token kedaluwarsa.
///
/// Halaman menangani error form sendiri; controller hanya mengubah state sesi
/// setelah token berhasil disimpan.
class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required AuthRepository repository,
    required TokenStore tokenStorage,
    GoogleAuthClient? googleAuthClient,
  })  : _repository = repository,
        _tokenStorage = tokenStorage,
        _googleAuthClient = googleAuthClient,
        super(const AuthState.unknown());

  final AuthRepository _repository;
  final TokenStore _tokenStorage;
  final GoogleAuthClient? _googleAuthClient;

  /// Dipanggil sekali dari splash untuk memulihkan sesi tersimpan.
  Future<void> bootstrap() async {
    state = const AuthState.unknown();

    final hasToken = await _tokenStorage.hasValidToken();

    if (!hasToken) {
      await _tokenStorage.clear();
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      final user = await _repository.me();

      if (!user.role.canUseMobile) {
        await _tokenStorage.clear();
        state = const AuthState.unauthenticated(
          errorMessage: 'Akun ini hanya dapat menggunakan panel web.',
        );
        return;
      }

      state = AuthState.authenticated(user);
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.isForbidden) {
        await _tokenStorage.clear();
        state = AuthState.unauthenticated(
          errorMessage: error.isUnauthorized
              ? 'Sesi Anda telah berakhir. Silakan masuk kembali.'
              : error.message,
        );
        return;
      }

      // Gangguan jaringan: token dipertahankan agar splash bisa mencoba lagi.
      state = AuthState.unknown(errorMessage: error.message);
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    clearError();

    final session = await _repository.login(
      email: email,
      password: password,
    );

    await _storeSession(session);
  }

  Future<void> loginWithGoogle({
    required String idToken,
    UserRole? role,
    String? nis,
  }) async {
    clearError();

    final session = await _repository.loginWithGoogle(
      idToken: idToken,
      role: role,
      nis: nis,
    );

    if (session.user.role != UserRole.siswa &&
        session.user.role != UserRole.orangTua) {
      throw const ApiException(
        message: 'Login Google hanya tersedia untuk akun Siswa dan Orang Tua.',
      );
    }

    await _storeSession(session);
  }

  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String nis,
    required String nomorTelepon,
    String? alamat,
  }) {
    clearError();

    return _repository.register(
      role: role,
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      nis: nis,
      nomorTelepon: nomorTelepon,
      alamat: alamat,
    );
  }

  Future<void> verifyOtp({
    required String email,
    required String code,
  }) async {
    clearError();

    final session = await _repository.verifyOtp(
      email: email,
      code: code,
    );

    await _storeSession(session);
  }

  Future<String> resendOtp({required String email}) {
    return _repository.resendOtp(email: email);
  }

  Future<String> requestPasswordReset({required String email}) {
    clearError();

    return _repository.requestPasswordReset(email: email);
  }

  Future<String> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) {
    clearError();

    return _repository.resetPassword(
      email: email,
      code: code,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }

  Future<String> requestEmailChange({required String email}) {
    clearError();

    return _repository.requestEmailChange(email: email);
  }

  /// Verifikasi OTP perubahan email lalu perbarui sesi global.
  Future<UserProfile> verifyEmailChange({
    required String email,
    required String code,
  }) async {
    clearError();

    final user = await _repository.verifyEmailChange(
      email: email,
      code: code,
    );

    // Respons verifikasi tidak selalu memuat profil lengkap; ambil ulang agar
    // header akun (NIP/kelas) tetap tampil setelah email berganti.
    final lengkap = await _lengkapiProfil(user);

    if (state.status == AuthStatus.authenticated) {
      state = AuthState.authenticated(lengkap);
    }

    return lengkap;
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } on ApiException {
      // Token tetap dibersihkan meskipun server tidak dapat dihubungi.
    } finally {
      try {
        await _googleAuthClient?.signOut();
      } catch (_) {
        // Kegagalan signOut Google tidak boleh menghalangi logout lokal.
      }
      await _tokenStorage.clear();
      state = const AuthState.unauthenticated();
    }
  }

  /// Dipanggil ApiClient saat server menolak token (401).
  Future<void> handleUnauthorized() async {
    await _tokenStorage.clear();

    if (state.status != AuthStatus.unauthenticated) {
      state = const AuthState.unauthenticated(
        errorMessage: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.withError(null);
    }
  }

  Future<void> _storeSession(AuthSession session) async {
    await _tokenStorage.save(
      token: session.accessToken,
      expiresIn: session.expiresInDuration,
    );

    state = AuthState.authenticated(await _lengkapiProfil(session.user));
  }

  /// Login/OTP hanya mengirim data dasar user. Profil lengkap (kelas, NIS,
  /// `siswa_id`) diambil dari `/api/auth/me` agar halaman siswa tidak kosong.
  Future<UserProfile> _lengkapiProfil(UserProfile user) async {
    if (user.profil != null) {
      return user;
    }

    try {
      return await _repository.me();
    } on ApiException {
      // Tetap masuk dengan data dasar bila pengambilan profil gagal.
      return user;
    }
  }
}
