import 'package:projek/core/network/api_exception.dart';
import 'package:projek/core/storage/token_storage.dart';
import 'package:projek/auth/data/auth_repository.dart';
import 'package:projek/auth/data/google_auth_client.dart';
import 'package:projek/auth/models/auth_session.dart';
import 'package:projek/auth/models/register_result.dart';
import 'package:projek/shared/models/user_profile.dart';

class FakeTokenStore implements TokenStore {
  FakeTokenStore({this.token, this.expiresAt});

  String? token;
  DateTime? expiresAt;
  int saveCalls = 0;
  int clearCalls = 0;

  @override
  Future<void> save({
    required String token,
    required Duration expiresIn,
  }) async {
    this.token = token;
    expiresAt = DateTime.now().add(expiresIn);
    saveCalls++;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<DateTime?> readExpiresAt() async => expiresAt;

  @override
  Future<bool> hasValidToken() async {
    return token != null &&
        token!.isNotEmpty &&
        (expiresAt == null || expiresAt!.isAfter(DateTime.now()));
  }

  @override
  Future<void> clear() async {
    token = null;
    expiresAt = null;
    clearCalls++;
  }
}

class FakeAuthRepository implements AuthRepository {
  AuthSession? loginSession;
  ApiException? loginError;
  int loginCalls = 0;
  String? lastLoginEmail;

  AuthSession? googleSession;
  ApiException? googleError;
  int googleCalls = 0;
  String? lastGoogleIdToken;
  UserRole? lastGoogleRole;
  String? lastGoogleNis;

  String forgotMessage =
      'Jika email terdaftar, kode pengaturan ulang kata sandi telah dikirim.';
  ApiException? forgotError;
  int forgotCalls = 0;

  String resetMessage =
      'Kata sandi berhasil diperbarui. Silakan masuk dengan kata sandi baru.';
  ApiException? resetError;
  int resetCalls = 0;

  RegisterResult? registerResult;
  ApiException? registerError;
  int registerCalls = 0;
  String? lastRegisterNis;
  String? lastRegisterNomorTelepon;
  String? lastRegisterAlamat;
  UserRole? lastRegisterRole;

  AuthSession? verifySession;
  ApiException? verifyError;
  int verifyCalls = 0;
  String? lastOtpCode;

  String resendMessage =
      'Jika email terdaftar dan belum terverifikasi, kode OTP baru telah dikirim.';
  ApiException? resendError;
  int resendCalls = 0;

  UserProfile? meUser;
  ApiException? meError;
  int meCalls = 0;

  String emailChangeMessage = 'Kode OTP telah dikirim ke email baru Anda.';
  ApiException? emailChangeRequestError;
  int emailChangeRequestCalls = 0;
  String? lastEmailChangeEmail;

  UserProfile? emailChangeUser;
  ApiException? emailChangeVerifyError;
  int emailChangeVerifyCalls = 0;
  String? lastEmailChangeCode;

  int logoutCalls = 0;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastLoginEmail = email;

    if (loginError != null) {
      throw loginError!;
    }

    return loginSession!;
  }

  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    UserRole? role,
    String? nis,
  }) async {
    googleCalls++;
    lastGoogleIdToken = idToken;
    lastGoogleRole = role;
    lastGoogleNis = nis;

    if (googleError != null) {
      throw googleError!;
    }

    return googleSession!;
  }

  @override
  Future<String> requestPasswordReset({required String email}) async {
    forgotCalls++;

    if (forgotError != null) {
      throw forgotError!;
    }

    return forgotMessage;
  }

  @override
  Future<String> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    resetCalls++;

    if (resetError != null) {
      throw resetError!;
    }

    return resetMessage;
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
    registerCalls++;
    lastRegisterRole = role;
    lastRegisterNis = nis;
    lastRegisterNomorTelepon = nomorTelepon;
    lastRegisterAlamat = alamat;

    if (registerError != null) {
      throw registerError!;
    }

    return registerResult!;
  }

  @override
  Future<AuthSession> verifyOtp({
    required String email,
    required String code,
  }) async {
    verifyCalls++;
    lastOtpCode = code;

    if (verifyError != null) {
      throw verifyError!;
    }

    return verifySession!;
  }

  @override
  Future<String> resendOtp({required String email}) async {
    resendCalls++;

    if (resendError != null) {
      throw resendError!;
    }

    return resendMessage;
  }

  @override
  Future<UserProfile> me() async {
    meCalls++;

    if (meError != null) {
      throw meError!;
    }

    return meUser!;
  }

  @override
  Future<String> requestEmailChange({required String email}) async {
    emailChangeRequestCalls++;
    lastEmailChangeEmail = email;

    if (emailChangeRequestError != null) {
      throw emailChangeRequestError!;
    }

    return emailChangeMessage;
  }

  @override
  Future<UserProfile> verifyEmailChange({
    required String email,
    required String code,
  }) async {
    emailChangeVerifyCalls++;
    lastEmailChangeEmail = email;
    lastEmailChangeCode = code;

    if (emailChangeVerifyError != null) {
      throw emailChangeVerifyError!;
    }

    return emailChangeUser!;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}

class FakeGoogleAuthClient implements GoogleAuthClient {
  GoogleAuthCredential? credential;
  Object? signInError;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  Future<GoogleAuthCredential?> signIn() async {
    signInCalls++;

    if (signInError != null) {
      throw signInError!;
    }

    return credential;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

UserProfile siswaUser({
  String name = 'Raka Pratama',
  String email = 'siswa1@scholanexa.test',
}) {
  return UserProfile(
    id: 1,
    name: name,
    email: email,
    role: UserRole.siswa,
    isActive: true,
    emailVerifiedAt: DateTime.utc(2026, 1, 1),
    profil: UserProfil(
      siswaId: 10,
      nis: '2026001',
      nama: name,
      kelasId: 3,
      kelas: 'XII IPA 1',
      tingkat: 12,
    ),
  );
}

UserProfile guruUser({
  String name = 'Ratna Wulandari',
  String email = 'guru1@scholanexa.test',
}) {
  return UserProfile(
    id: 2,
    name: name,
    email: email,
    role: UserRole.guru,
    isActive: true,
    emailVerifiedAt: DateTime.utc(2026, 1, 1),
    profil: UserProfil(
      guruId: 20,
      nip: '198701012010012001',
      nama: name,
      nomorTelepon: '081234567890',
    ),
  );
}

UserProfile orangTuaUser({
  String name = 'Budi Santoso',
  String email = 'orangtua1@scholanexa.test',
}) {
  return UserProfile(
    id: 3,
    name: name,
    email: email,
    role: UserRole.orangTua,
    isActive: true,
    emailVerifiedAt: DateTime.utc(2026, 1, 1),
    profil: UserProfil(
      orangTuaId: 30,
      nama: name,
      anak: const [
        AnakProfil(
          siswaId: 10,
          nis: '2026001',
          nama: 'Raka Pratama',
          kelas: 'XII IPA 1',
        ),
      ],
    ),
  );
}

UserProfile adminUser() {
  return const UserProfile(
    id: 9,
    name: 'Admin Sekolah',
    email: 'admin@scholanexa.test',
    role: UserRole.admin,
    isActive: true,
  );
}

AuthSession sessionFor(UserProfile user) {
  return AuthSession(
    accessToken: 'token-${user.role.value}',
    expiresIn: 3600,
    user: user,
  );
}
