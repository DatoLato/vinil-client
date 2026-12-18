import '../../../core/api_client.dart';
import '../../settings/data/settings_repository.dart';

/// Регистрация и вход. Токен и имя хранит SettingsRepository
/// (SharedPreferences), ApiClient цепляет их на каждом запросе.
class AuthRepository {
  AuthRepository(this._api, this._settings);

  final ApiClient _api;
  final SettingsRepository _settings;

  bool get isLoggedIn => _settings.authToken.isNotEmpty;

  String get username => _settings.authUsername;

  Future<void> register(String username, String password) =>
      _submit('/api/v1/auth/register', username, password);

  Future<void> login(String username, String password) =>
      _submit('/api/v1/auth/login', username, password);

  Future<void> _submit(String path, String username, String password) async {
    final data = await _api.post(path, {
      'username': username.trim(),
      'password': password,
    });
    final token = (data is Map && data['token'] is String)
        ? data['token'] as String
        : '';
    if (token.isEmpty) {
      throw ApiException(message: 'сервер не вернул токен');
    }
    await _settings.setAuthToken(token);
    final name = (data is Map && data['username'] is String)
        ? data['username'] as String
        : username.trim();
    await _settings.setAuthUsername(name);
  }

  Future<void> logout() => _settings.clearAuth();
}
