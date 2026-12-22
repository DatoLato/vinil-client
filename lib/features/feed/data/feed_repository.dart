import '../../../core/api_client.dart';

/// Элемент персональной ленты: кто, что и когда (релиз — из общего кэша CRM).
class FeedItem {
  const FeedItem({
    required this.username,
    required this.type,
    required this.discogsId,
    required this.artist,
    required this.title,
    required this.coverThumbUrl,
    required this.createdAt,
  });

  final String username;
  /// ADDED — релиз добавлен в коллекцию, WANTED — добавлен в «Хочу».
  final String type;
  final int discogsId;
  final String artist;
  final String title;
  final String? coverThumbUrl;
  final DateTime createdAt;

  factory FeedItem.fromJson(Map<String, dynamic> json) => FeedItem(
        username: (json['username'] ?? '').toString(),
        type: (json['type'] ?? '').toString(),
        discogsId: (json['discogs_id'] as num?)?.toInt() ?? 0,
        artist: (json['artist'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        coverThumbUrl: (json['cover_thumb_url'] ?? '').toString().isEmpty
            ? null
            : (json['cover_thumb_url']).toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString())
                ?.toLocal() ??
            DateTime.now(),
      );
}

/// Репозиторий подписок и ленты: /api/v1/users/{username}/subscribe, /api/v1/feed.
class FeedRepository {
  FeedRepository(this._api);

  final ApiClient _api;

  /// Персональная лента: последние события тех, на кого подписаны.
  Future<List<FeedItem>> feed() async {
    final data = await _api.get('/api/v1/feed');
    final List raw = data is List
        ? data
        : (data is Map && data['items'] is List ? data['items'] as List : const []);
    return raw.whereType<Map<String, dynamic>>().map(FeedItem.fromJson).toList();
  }

  /// Подписан ли текущий пользователь на полку [username].
  Future<bool> isSubscribed(String username) async {
    final data = await _api.get('/api/v1/users/$username/subscribed');
    return data is Map && data['subscribed'] == true;
  }

  Future<void> subscribe(String username) async {
    await _api.post('/api/v1/users/$username/subscribe', {});
  }

  Future<void> unsubscribe(String username) async {
    await _api.delete('/api/v1/users/$username/subscribe');
  }
}
