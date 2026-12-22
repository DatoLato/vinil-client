import 'dart:convert';

import 'package:http/http.dart' as http;

/// Найденный трек-превью: 30 секунд, mp4/m4a — just_audio играет из коробки.
class ListenPreview {
  const ListenPreview({
    required this.artist,
    required this.track,
    required this.previewUrl,
  });

  final String artist;
  final String track;
  final String previewUrl;
}

/// Превью-поиск через iTunes Search API (без ключей, напрямую из клиента).
/// Если релиз не найден — кнопка откроет поиск в Яндекс Музыке.
class ListenRepository {
  ListenRepository([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  Future<ListenPreview?> findPreview(String artist, String title) async {
    final term = Uri.encodeComponent('$artist $title'.trim());
    final uri = Uri.parse(
        'https://itunes.apple.com/search?term=$term&entity=song&limit=5');
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final List results = (data is Map ? data['results'] : null) ?? const [];
      for (final item in results.whereType<Map<String, dynamic>>()) {
        final url = (item['previewUrl'] ?? '').toString();
        if (url.isNotEmpty) {
          return ListenPreview(
            artist: (item['artistName'] ?? '').toString(),
            track: (item['trackName'] ?? '').toString(),
            previewUrl: url,
          );
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Uri yandexMusicSearch(String artist, String title) => Uri.parse(
      'https://music.yandex.ru/search?text=${Uri.encodeComponent('$artist $title'.trim())}');
}
