import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Исключение с HTTP-статусом и человекочитаемым сообщением.
class ApiException implements Exception {
  ApiException({required this.message, this.statusCode});

  final int? statusCode;
  final String message;

  String get friendly {
    switch (statusCode) {
      case 400:
        return 'Сервер отверг данные: $message';
      case 401:
        return 'Требуется вход: $message';
      case 404:
        return 'Релиз не найден в Discogs';
      case 429:
        return 'Превышен лимит запросов к Discogs, попробуй чуть позже';
      case 502:
        return 'Сервис поиска недоступен (Discogs)';
      default:
        return 'Ошибка сети: $message';
    }
  }

  @override
  String toString() => message;
}

/// Тонкая обёртка над http.Client. Базовый URL читается на каждый запрос,
/// чтобы смена адреса в настройках не требовала пересоздания зависимостей.
class ApiClient {
  ApiClient({
    required this.baseUrlProvider,
    http.Client? client,
    this.authTokenProvider,
  }) : _client = client ?? http.Client();

  final String Function() baseUrlProvider;
  final http.Client _client;

  /// Токен читается на каждый запрос: логин/лог-аут подхватываются
  /// без пересоздания клиента.
  final String Function()? authTokenProvider;

  Map<String, String> _authHeaders() {
    final token = authTokenProvider?.call() ?? '';
    if (token.isEmpty) return const {};
    return {'Authorization': 'Bearer $token'};
  }

  /// Таймаут на каждый запрос: без него при недоступном сервере
  /// спиннер крутится бесконечно.
  static const _requestTimeout = Duration(seconds: 15);

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = baseUrlProvider().trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Future<dynamic> _send(
    Future<http.Response> Function() action,
  ) async {
    http.Response response;
    try {
      response = await action().timeout(_requestTimeout);
    } on TimeoutException {
      throw ApiException(
          message: 'сервер не отвечает уже 15 секунд — проверь доступность CRM извне');
    } catch (_) {
      throw ApiException(message: 'не удалось подключиться к серверу');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        return response.body;
      }
    }
    String detail = response.body;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        detail = (decoded['message'] ?? decoded['error'] ?? response.body)
            .toString();
      }
    } catch (_) {
      // оставляем тело как есть
    }
    throw ApiException(message: detail, statusCode: response.statusCode);
  }

  Future<dynamic> get(String path, [Map<String, String>? query]) =>
      _send(() => _client.get(_uri(path, query), headers: _authHeaders()));

  Future<dynamic> post(String path, Object? body) => _send(
        () => _client.post(
          _uri(path),
          headers: {
            'Content-Type': 'application/json',
            ..._authHeaders(),
          },
          body: jsonEncode(body),
        ),
      );

  Future<dynamic> patch(String path, Object? body) => _send(
        () => _client.patch(
          _uri(path),
          headers: {
            'Content-Type': 'application/json',
            ..._authHeaders(),
          },
          body: jsonEncode(body),
        ),
      );

  Future<void> delete(String path) async {
    await _send(() => _client.delete(_uri(path), headers: _authHeaders()));
  }
}
