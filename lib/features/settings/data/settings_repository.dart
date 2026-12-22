import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config.dart';

/// Хранит токен/имя пользователя. Базовый URL CRM захардкожен в
/// AppConfig.defaultCrmBaseUrl: если когда-нибудь понадобится гибкость — верни
/// чтение из _prefs, как раньше (stored ?? default).
class SettingsRepository {
  SettingsRepository._(this._prefs);

  static Future<SettingsRepository> load() async =>
      SettingsRepository._(await SharedPreferences.getInstance());

  static const _authTokenKey = 'auth_token';
  static const _authUsernameKey = 'auth_username';
  static const _amoledKey = 'amoled';

  final SharedPreferences _prefs;

  /// Адрес CRM захардкожен — читаем константу, сохранённый URL игнорируем.
  String get crmBaseUrl => AppConfig.defaultCrmBaseUrl;

  // ---------- Авторизация ----------

  /// JWT-токен; пустая строка = не авторизован.
  String get authToken => _prefs.getString(_authTokenKey) ?? '';

  Future<void> setAuthToken(String token) =>
      _prefs.setString(_authTokenKey, token);

  String get authUsername => _prefs.getString(_authUsernameKey) ?? '';

  Future<void> setAuthUsername(String username) =>
      _prefs.setString(_authUsernameKey, username);

  // ---------- Внешний вид ----------

  /// Чёрный фон (AMOLED) — по умолчанию выключен.
  bool get amoled => _prefs.getBool(_amoledKey) ?? false;

  Future<void> setAmoled(bool value) => _prefs.setBool(_amoledKey, value);

  /// Полный выход: токен и имя.
  Future<void> clearAuth() async {
    await _prefs.remove(_authTokenKey);
    await _prefs.remove(_authUsernameKey);
  }
}
