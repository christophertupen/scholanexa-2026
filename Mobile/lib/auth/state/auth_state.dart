import '../../shared/models/user_profile.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

/// Status sesi global yang dipakai router dan halaman.
class AuthState {
  const AuthState._({
    required this.status,
    this.user,
    this.errorMessage,
  });

  const AuthState.unknown({String? errorMessage})
      : this._(
          status: AuthStatus.unknown,
          errorMessage: errorMessage,
        );

  const AuthState.unauthenticated({String? errorMessage})
      : this._(
          status: AuthStatus.unauthenticated,
          errorMessage: errorMessage,
        );

  const AuthState.authenticated(UserProfile user)
      : this._(
          status: AuthStatus.authenticated,
          user: user,
        );

  final AuthStatus status;
  final UserProfile? user;

  /// Pesan global, misalnya sesi kedaluwarsa atau gagal memulihkan sesi.
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  AuthState withError(String? message) {
    return AuthState._(
      status: status,
      user: user,
      errorMessage: message,
    );
  }
}
