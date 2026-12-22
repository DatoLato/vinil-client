import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../listen/ui/listen_button.dart';
import '../bloc/copy_detail_bloc.dart';
import '../models/copy.dart';

class CopyDetailScreen extends StatefulWidget {
  const CopyDetailScreen({super.key});

  @override
  State<CopyDetailScreen> createState() => _CopyDetailScreenState();
}

class _CopyDetailScreenState extends State<CopyDetailScreen> {
  late final TextEditingController _notes;
  late final TextEditingController _shelf;
  late final TextEditingController _purchasePrice;
  late final TextEditingController _purchaseDate;
  late final TextEditingController _barcode;
  String? _status;
  String? _conditionMedia;
  String? _conditionSleeve;
  bool? _digitized;
  bool _initialized = false;

  void _syncFromCopy(VinylCopy copy) {
    if (_initialized) return;
    _initialized = true;
    _notes = TextEditingController(text: copy.notes ?? '');
    _shelf = TextEditingController(text: copy.shelf ?? '');
    _purchasePrice = TextEditingController(text: copy.purchasePrice ?? '');
    _purchaseDate = TextEditingController(text: copy.purchaseDate ?? '');
    _barcode = TextEditingController(text: copy.barcode ?? '');
    _status = copy.status;
    _conditionMedia = copy.conditionMedia;
    _conditionSleeve = copy.conditionSleeve;
    _digitized = copy.digitized;
  }

  void _submit() {
    final bloc = context.read<CopyDetailBloc>();
    final fields = <String, Object?>{
      'status': _status,
      'condition_media': _conditionMedia,
      'condition_sleeve': _conditionSleeve,
      'digitized': _digitized,
      'shelf': _shelf.text.trim().isEmpty ? null : _shelf.text.trim(),
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'purchase_price': _purchasePrice.text.trim().isEmpty
          ? null
          : _purchasePrice.text.trim(),
      'purchase_date':
          _purchaseDate.text.trim().isEmpty ? null : _purchaseDate.text.trim(),
      'barcode': _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
    }..removeWhere((_, value) => value == null);

    bloc.add(CopyDetailUpdated(fields));
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить копию?'),
        content:
            const Text('Экземпляр будет удалён из коллекции безвозвратно.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<CopyDetailBloc>().add(
          CopyDetailDeleted(context.read<CopyDetailBloc>().state.copy!.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CopyDetailBloc, CopyDetailState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(failure)));
        }
        if (state.saved) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Сохранено')));
        }
        if (state.deleted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final copy = state.copy;
        if (copy == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Копия')),
            body: state.failure == null
                ? const Center(child: CircularProgressIndicator())
                : Center(child: Text(state.failure!)),
          );
        }
        _syncFromCopy(copy);
        final release = copy.release;
        return Scaffold(
          appBar: AppBar(
            title: Text(copy.title.isEmpty ? copy.barcode : copy.title),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Удалить',
                onPressed: () => _confirmDelete(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: state.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: const Text('Сохранить'),
            onPressed: state.isSaving ? null : _submit,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (release != null)
                _ReleaseCard(release: release, copyId: copy.id)
              else
                Text(
                  'Релиз не загружен (barcode ${copy.barcode})',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              const SizedBox(height: 16),
              _SectionHeader('Копия'),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Статус',
                  border: OutlineInputBorder(),
                ),
                items: VinylCopy.statuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _status = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _conditionMedia,
                      decoration: const InputDecoration(
                        labelText: 'Диск (media)',
                        border: OutlineInputBorder(),
                      ),
                      items: VinylCopy.gradings
                          .map(
                              (g) => DropdownMenuItem(value: g, child: Text(g)))
                          .toList(),
                      onChanged: (v) => setState(() => _conditionMedia = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _conditionSleeve,
                      decoration: const InputDecoration(
                        labelText: 'Конверт (sleeve)',
                        border: OutlineInputBorder(),
                      ),
                      items: VinylCopy.gradings
                          .map(
                              (g) => DropdownMenuItem(value: g, child: Text(g)))
                          .toList(),
                      onChanged: (v) => setState(() => _conditionSleeve = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Оцифровано'),
                subtitle: copy.digitizedAt == null
                    ? const Text('После сохранения CRM проставит дату сама')
                    : Text('Оцифровано: ${copy.digitizedAt!}'),
                value: _digitized ?? copy.digitized,
                onChanged: (v) => setState(() => _digitized = v),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _shelf,
                      decoration: const InputDecoration(
                        labelText: 'Полка',
                        hintText: 'A',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _purchasePrice,
                      decoration: const InputDecoration(
                        labelText: 'Цена покупки',
                        hintText: '1490.00',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _purchaseDate,
                      decoration: const InputDecoration(
                        labelText: 'Дата покупки (YYYY-MM-DD)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _barcode,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Баркод (заполняется сканером)',
                  hintText: '19075801121',
                  border: OutlineInputBorder(),
                  // Подсказка: поле нельзя редактировать вручную.
                  suffixIcon: Icon(Icons.lock_outline, size: 18),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                decoration: const InputDecoration(
                  labelText: 'Заметки',
                  border: OutlineInputBorder(),
                ),
                minLines: 2,
                maxLines: 5,
              ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release, required this.copyId});

  final VinylRelease release;
  final int copyId;

  @override
  Widget build(BuildContext context) {
    final cover = release.coverUrl;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                cover == null
                    ? const Icon(Icons.album, size: 72)
                    : GestureDetector(
                        onTap: () => _openFullCover(context, cover, copyId),
                        child: Hero(
                          tag: 'vinyl-cover-$copyId',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: cover,
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              fadeInDuration: const Duration(milliseconds: 150),
                              placeholder: (_, __) => const ColoredBox(
                                  color: VinylPalette.surfaceVariant),
                              errorWidget: (_, __, ___) => const ColoredBox(
                                color: VinylPalette.surfaceVariant,
                                child: Icon(Icons.album,
                                    size: 48, color: VinylPalette.accentDim),
                              ),
                            ),
                          ),
                        ),
                      ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(release.title,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(release.artist,
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        [
                          release.year,
                          release.country,
                          release.format,
                          release.label,
                          release.catalogNumber,
                        ]
                            .whereType<String>()
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                ListenButton(
                    artist: release.artist, title: release.title),
              ],
            ),
            if (release.tracks.isNotEmpty) ...[
              const Divider(height: 24),
              Text('Трек-лист', style: Theme.of(context).textTheme.titleSmall),
              ...release.tracks.map(
                (track) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(track.position,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                      Expanded(child: Text(track.title)),
                      if (track.duration != null)
                        Text(track.duration!,
                            style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

/// Полноэкранный просмотр обложки: Hero-перелёт из карточки,
/// пинч-зум через InteractiveViewer, тап — закрыть.
void _openFullCover(BuildContext context, String url, int copyId) {
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) =>
          _CoverPage(url: url, tag: 'vinyl-cover-$copyId'),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _CoverPage extends StatelessWidget {
  const _CoverPage({required this.url, required this.tag});

  final String url;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: Hero(
            tag: tag,
            child: InteractiveViewer(
              maxScale: 4,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                errorWidget: (_, __, ___) => const Icon(Icons.album,
                    size: 64, color: VinylPalette.accentDim),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Коснись, чтобы закрыть · щипок — зум',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
