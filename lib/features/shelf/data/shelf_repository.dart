import '../../../core/api_client.dart';
import '../../collection/models/copy.dart';

/// Каталог публичных полок для вкладки «Поиск».
class ShelfPreview {
  const ShelfPreview({required this.username, required this.copies});

  final String username;
  final int copies;

  factory ShelfPreview.fromJson(Map<String, dynamic> json) => ShelfPreview(
        username: (json['username'] ?? '').toString(),
        copies: (json['copies'] as num?)?.toInt() ?? 0,
      );
}

/// Чужая публичная полка: read-only, без личных данных (их решает CRM).
class ShelfRepository {
  ShelfRepository(this._api);

  final ApiClient _api;

  Future<List<VinylCopy>> getCopies(String username) async {
    final data = await _api.get('/api/v1/users/$username/copies');
    final List raw = data is List
        ? data
        : (data is Map && data['items'] is List ? data['items'] as List : const []);
    return raw.whereType<Map<String, dynamic>>().map(VinylCopy.fromJson).toList();
  }

  /// Каталог публичных полок: пустой q — все открытые (крупнейшие сверху),
  /// непустой — частичное совпадение по имени без учёта регистра.
  Future<List<ShelfPreview>> searchShelves(String q) async {
    final data = await _api.get('/api/v1/users', {'q': q});
    final List raw = data is List
        ? data
        : (data is Map && data['items'] is List ? data['items'] as List : const []);
    return raw.whereType<Map<String, dynamic>>().map(ShelfPreview.fromJson).toList();
  }
}
