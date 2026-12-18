import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config.dart';

/// Хранит базовый URL CRM. Меняется в настройках приложения,
/// ApiClient подхватывает значение на каждом запросе.
class SettingsRepository {
  SettingsRepository._(this._prefs);

  static Future<SettingsRepository> load() async =>
      SettingsRepository._(await SharedPreferences.getInstance());

  static const _crmKey = 'crm_base_url';
  static const _authTokenKey = 'auth_token';
  static const _authUsernameKey = 'auth_username';

  final SharedPreferences _prefs;

  String get crmBaseUrl {
    final stored = _prefs.getString(_crmKey);
    return (stored == null || stored.isEmpty)
        ? AppConfig.defaultCrmBaseUrl
        : stored;
  }

  Future<void> setCrmBaseUrl(String value) async {
    final trimmed = value.trim().replaceAll(RegExp(r'/+$'), '');
    await _prefs.setString(_crmKey, trimmed);
  }

  // ---------- Авторизация ----------

  /// JWT-токен; пустая строка = не авторизован.
  String get authToken => _prefs.getString(_authTokenKey) ?? '';

  Future<void> setAuthToken(String token) =>
      _prefs.setString(_authTokenKey, token);

  String get authUsername => _prefs.getString(_authUsernameKey) ?? '';

  Future<void> setAuthUsername(String username) =>
      _prefs.setString(_authUsernameKey, username);

  /// Полный выход: токен и имя.
  Future<void> clearAuth() async {
    await _prefs.remove(_authTokenKey);
    await _prefs.remove(_authUsernameKey);
  }
}
