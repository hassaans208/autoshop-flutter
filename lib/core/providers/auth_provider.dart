import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/token_storage.dart';
import '../models/user.dart';
import 'api_providers.dart';

class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    ApiClient.instance.onForceLogout = () {
      state = const AsyncData(null);
    };
    final token = await TokenStorage.instance.read();
    if (token == null) return null;
    try {
      return await ref.read(authApiProvider).me();
    } catch (_) {
      await TokenStorage.instance.clear();
      return null;
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(authApiProvider).login(email, password);
      return result.user;
    });
  }

  Future<void> autologin(String email, String passwordHash) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(authApiProvider).autologin(email, passwordHash);
      return result.user;
    });
  }

  /// Re-fetches /auth/me without a full provider rebuild — called on app
  /// resume so server-side flag/branding changes (e.g. an admin toggling
  /// AIAssistantEnabled) show up without the user having to force-kill the app.
  Future<void> refresh() async {
    final token = await TokenStorage.instance.read();
    if (token == null) return;
    try {
      final user = await ref.read(authApiProvider).me();
      state = AsyncData(user);
    } catch (_) {
      // Keep showing the last-known user; a transient network error on
      // resume shouldn't log anyone out.
    }
  }

  Future<void> logout() async {
    await ref.read(authApiProvider).logout();
    state = const AsyncData(null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
