import '../../../core/api_client.dart';
import '../../collection/models/copy.dart';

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
}
