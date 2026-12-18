import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config.dart';

/// Хранит базовый URL CRM. Меняется в настройках приложения,
/// ApiClient подхватывает значение на каждом запросе.
class SettingsRepository {
  SettingsRepository._(this._prefs);

  static Future<SettingsRepository> load() async =>
      SettingsRepository._(await SharedPreferences.getInstance());

  static const _crmKey = 'crm_base_url';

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
}
