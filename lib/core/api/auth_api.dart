import '../models/user.dart';
import 'api_client.dart';
import 'token_storage.dart';

class AuthResult {
  AuthResult({required this.token, required this.user});
  final String token;
  final AppUser user;
}

class AuthApi {
  AuthApi(this._client);
  final ApiClient _client;

  Future<AuthResult> login(String email, String password) async {
    final r = await _client.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'email': email, 'password': password},
      auth: false,
      map: (d) => d as Map<String, dynamic>,
    );
    final result = AuthResult(token: r['token'], user: AppUser.fromJson(r['user']));
    await TokenStorage.instance.write(result.token);
    return result;
  }

  Future<AppUser> me() => _client.get<AppUser>('/auth/me', map: (d) => AppUser.fromJson(d));

  /// Mirrors the web app's `/autologin/:email?PasswordHash=...` link flow —
  /// used when a staff member opens a one-tap login link shared by an owner.
  Future<AuthResult> autologin(String email, String passwordHash) async {
    final r = await _client.post<Map<String, dynamic>>(
      '/auth/autologin',
      body: {'email': email, 'passwordHash': passwordHash},
      auth: false,
      map: (d) => d as Map<String, dynamic>,
    );
    final result = AuthResult(token: r['token'], user: AppUser.fromJson(r['user']));
    await TokenStorage.instance.write(result.token);
    return result;
  }

  Future<void> logout() async {
    try {
      await _client.post('/auth/logout');
    } catch (_) {
      // best-effort; always clear locally regardless
    }
    await TokenStorage.instance.clear();
  }
}
