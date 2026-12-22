import 'package:just_audio/just_audio.dart';

/// Общий плеер для превью: один AudioPlayer на всё приложение.
/// Новый трек глушит предыдущий (никакого «звука поверх»), пауза/продолжение
/// работают с любой кнопки, при уходе с экрана кнопка гасит свой трек.
class ListenService {
  ListenService._();

  static final AudioPlayer _player = AudioPlayer();
  static String? _key;

  static bool isPlaying(String key) => _key == key;

  static Future<void> playPreview(String key, String url) async {
    if (_key != key) {
      await _player.stop();
      await _player.setUrl(url);
      _key = key;
    }
    await _player.play();
  }

  static Future<void> pause() async => _player.pause();

  static Future<void> resume() async => _player.play();

  /// Остановить трек, если играет именно этот ключ (вызов из dispose кнопки).
  static Future<void> stopIf(String key) async {
    if (_key == key) {
      _key = null;
      await _player.stop();
    }
  }
}
