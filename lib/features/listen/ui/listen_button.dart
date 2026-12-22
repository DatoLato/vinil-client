import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme.dart';
import '../data/listen_repository.dart';
import '../data/listen_service.dart';

/// Кнопка «Слушать»: 30-секундное превью через iTunes, при неудаче —
/// поиск в Яндекс Музыке. Плеер общий (ListenService): второй трек
/// глушит первый, пауза/продолжение доступны из любой кнопки.
class ListenButton extends StatefulWidget {
  const ListenButton({super.key, required this.artist, required this.title});

  final String artist;
  final String title;

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

enum _ListenState { idle, loading, playing, paused }

class _ListenButtonState extends State<ListenButton> {
  final ListenRepository _repo = ListenRepository();
  /// Уникальный ключ трека этой кнопки.
  final String _key = UniqueKey().toString();
  _ListenState _state = _ListenState.idle;

  @override
  void dispose() {
    // Уход с экрана останавливает именно свой трек, не чужой.
    ListenService.stopIf(_key);
    super.dispose();
  }

  Future<void> _openYandexMusic() async {
    final uri = ListenRepository.yandexMusicSearch(widget.artist, widget.title);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('не удалось открыть Яндекс Музыку')),
      );
    }
  }

  Future<void> _startPreview() async {
    setState(() => _state = _ListenState.loading);
    final preview = await _repo.findPreview(widget.artist, widget.title);
    if (!mounted) return;
    if (preview == null) {
      setState(() => _state = _ListenState.idle);
      await _openYandexMusic();
      return;
    }
    try {
      await ListenService.playPreview(_key, preview.previewUrl);
      if (!mounted) return;
      setState(() => _state = _ListenState.playing);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${preview.artist} — ${preview.track} (превью 30 сек)'),
      ));
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _ListenState.idle);
      await _openYandexMusic();
    }
  }

  Future<void> _onTap() async {
    if (_state == _ListenState.loading) return;
    if (_state == _ListenState.playing) {
      await ListenService.pause();
      if (!mounted) return;
      setState(() => _state = _ListenState.paused);
      return;
    }
    if (_state == _ListenState.paused) {
      await ListenService.resume();
      if (!mounted) return;
      setState(() => _state = _ListenState.playing);
      return;
    }
    await _startPreview();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tooltip) = switch (_state) {
      _ListenState.idle => (Icons.headphones, 'Слушать'),
      _ListenState.loading => (null, 'Ищем превью…'),
      _ListenState.playing => (Icons.pause, 'Пауза'),
      _ListenState.paused => (Icons.play_arrow, 'Продолжить'),
    };
    return IconButton(
      icon: icon == null
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: VinylPalette.accent),
            )
          : Icon(icon, color: VinylPalette.accentDim),
      tooltip: tooltip,
      onPressed: _onTap,
    );
  }
}
