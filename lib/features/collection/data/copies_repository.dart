import '../../../core/api_client.dart';
import '../models/copy.dart';

/// Репозиторий к CRM: /api/v1/copies.
class CopiesRepository {
  CopiesRepository(this._api);

  final ApiClient _api;

  static const _path = '/api/v1/copies';

  Future<List<VinylCopy>> list(
      {CopyFilters filters = const CopyFilters()}) async {
    final data = await _api.get(_path, filters.toQuery());
    final List raw = data is List
        ? data
        : (data is Map && data['items'] is List
            ? data['items'] as List
            : const []);
    return raw
        .whereType<Map<String, dynamic>>()
        .map(VinylCopy.fromJson)
        .toList();
  }

  Future<VinylCopy> get(int id) async {
    final data = await _api.get('$_path/$id');
    return VinylCopy.fromJson(data as Map<String, dynamic>);
  }

  /// Сценарий «навёл камеру на наклейку»: CRM сама сходу ходит в lookup за релизом.
  Future<VinylCopy> add(String barcode) async {
    final data = await _api.post(_path, {'barcode': barcode});
    return VinylCopy.fromJson(data as Map<String, dynamic>);
  }

  /// Частичное обновление: шлём только переданные поля (PATCH-семантика CRM).
  Future<VinylCopy> update(int id, Map<String, Object?> fields) async {
    final data = await _api.patch('$_path/$id', fields);
    return VinylCopy.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(int id) => _api.delete('$_path/$id');

  Future<VinylCopy> addWanted(int discogsId) async {
    final data = await _api.post('$_path/wanted', {'discogs_id': discogsId});
    return VinylCopy.fromJson(data as Map<String, dynamic>);
  }
}
