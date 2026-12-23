import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/files/berkas_downloader.dart';
import '../../core/files/berkas_pengambil.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../data/google_auth_client.dart';
import 'auth_controller.dart';
import 'auth_state.dart';

final tokenStorageProvider = Provider<TokenStore>((ref) {
  return TokenStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(tokenStorage: ref.watch(tokenStorageProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(ref.watch(apiClientProvider));
});

final pengunduhBerkasProvider = Provider<PengunduhBerkas>((ref) {
  return OpenFilePengunduhBerkas(ref.watch(apiClientProvider));
});

final pengambilBerkasProvider = Provider<PengambilBerkas>((ref) {
  return ApiPengambilBerkas(ref.watch(apiClientProvider));
});

final googleAuthClientProvider = Provider<GoogleAuthClient>((ref) {
  final apiClient = ref.watch(apiClientProvider);

  return PluginGoogleAuthClient(
    serverClientIdLoader: () async {
      final data = await apiClient.getJson('/api/auth/google/config');
      final clientId = data['server_client_id'];

      return clientId is String ? clientId : null;
    },
  );
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(
    repository: ref.watch(authRepositoryProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    googleAuthClient: ref.watch(googleAuthClientProvider),
  );

  // Pasang setelah controller ada agar ApiClient tidak ikut membuat controller
  // (menghindari dependensi melingkar).
  ref.watch(apiClientProvider).onUnauthorized = controller.handleUnauthorized;

  return controller;
});
