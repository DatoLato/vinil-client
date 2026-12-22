import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../collection/data/copies_repository.dart';
import '../../collection/models/copy.dart';
import '../../collection/models/release_group.dart';
import '../../../core/ui/states.dart';
import '../../../core/api_client.dart';
import '../../feed/data/feed_repository.dart';
import '../data/shelf_repository.dart';
import '../../listen/ui/listen_button.dart';

class PublicShelfScreen extends StatefulWidget {
  const PublicShelfScreen({super.key, required this.username});

  final String username;

  @override
  State<PublicShelfScreen> createState() => _PublicShelfScreenState();
}

class _PublicShelfScreenState extends State<PublicShelfScreen> {
  List<VinylCopy>? _copies;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  bool _subscribed = false;
  bool _subBusy = false;

  /// discogs_id релизов, которые уже добавлены в «Хочу» в этой сессии.
  final Set<String> _added = {};

  /// Мои копии: discogs_id → мой статус (owned/wanted/...). Кнопка «Хочу»
  /// должна смотреть на СВОЮ коллекцию, а не на статусы чужих пластинок.
  Map<String, String> _mine = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final copies =
          await context.read<ShelfRepository>().getCopies(widget.username);
      final mine = await context.read<CopiesRepository>().list();
      bool subscribed = false;
      try {
        subscribed =
            await context.read<FeedRepository>().isSubscribed(widget.username);
      } catch (_) {
        // Состояние подписки — необязательное украшение: полка важнее.
      }
      if (!mounted) return;
      setState(() {
        _subscribed = subscribed;
        _copies = copies;
        _mine = {
          for (final c in mine)
            if ((c.release?.discogsId ?? '').isNotEmpty)
              c.release!.discogsId!: c.status,
        };
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.friendly;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'не удалось загрузить полку';
        _loading = false;
      });
    }
  }

  Future<void> _want(VinylCopy copy) async {
    final id = copy.release?.discogsId ?? '';
    if (id.isEmpty || int.tryParse(id) == null || _busy) return;
    setState(() => _busy = true);
    try {
      final result =
          await context.read<CopiesRepository>().addWanted(int.parse(id));
      if (!mounted) return;
      setState(() {
        if (result.status == 'owned') {
          // Сервер вернул существующую копию: релиз уже в коллекции.
          _mine[id] = 'owned';
        } else {
          _added.add(id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.status == 'owned'
              ? 'Уже есть в вашей коллекции'
              : 'Добавлено в «Хочу»'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.friendly)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('не удалось добавить')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSubscription() async {
    if (_subBusy) return;
    setState(() => _subBusy = true);
    try {
      final feed = context.read<FeedRepository>();
      if (_subscribed) {
        await feed.unsubscribe(widget.username);
      } else {
        await feed.subscribe(widget.username);
      }
      if (!mounted) return;
      setState(() => _subscribed = !_subscribed);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_subscribed
            ? 'Подписка оформлена: события в «Ленте»'
            : 'Вы отписались'),
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.friendly)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('не удалось изменить подписку')),
      );
    } finally {
      if (mounted) setState(() => _subBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Полка ${widget.username}'),
        actions: [
          IconButton(
            icon: Icon(_subscribed
                ? Icons.person_remove
                : Icons.person_add_alt_1),
            tooltip: _subscribed ? 'Отписаться' : 'Подписаться',
            onPressed: _loading ? null : _toggleSubscription,
          ),
        ],
      ),
      body: _loading
          ? const VinylSkeletonList()
          : _error != null
              ? VinylErrorState(message: _error!, onRetry: _load)
              : _copies!.isEmpty
                  ? const VinylEmptyState(
                      icon: Icons.album,
                      title: 'Здесь пока пусто',
                      message: 'Полка скрыта или в ней нет пластинок')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: Builder(builder: (context) {
                        final groups = groupCopies(_copies!);
                        return ListView.builder(
                          itemCount: groups.length,
                          itemBuilder: (context, index) => _PublicTile(
                            group: groups[index],
                            onWant: _want,
                            added: _added,
                            mine: _mine,
                          ),
                        );
                      }),
                    ),
    );
  }
}

class _PublicTile extends StatelessWidget {
  const _PublicTile(
      {required this.group,
      required this.onWant,
      required this.added,
      required this.mine});

  final ReleaseGroup group;
  final void Function(VinylCopy) onWant;
  final Set<String> added;

  /// Мои статусы релизов: owned/wanted — кнопка неактивна и подписана.
  final Map<String, String> mine;

  @override
  Widget build(BuildContext context) {
    final copy = group.primary;
    final release = copy.release;
    final thumb = release?.coverThumbUrl;
    final meta = [
      release?.format,
      release?.color,
      if ((release?.year ?? '').isNotEmpty) release!.year!,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    final releaseId = release?.discogsId ?? '';
    // Статус КОПИИ ВЛАДЕЛЬЦА полки к моей кнопке отношения не имеет.
    final mineStatus = mine[releaseId];
    final owned = mineStatus == 'owned';
    final wanted = !owned &&
        (added.contains(releaseId) || mineStatus == 'wanted');

    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Hero(
              tag: 'public-cover-${copy.id}',
              child: thumb == null
                  ? Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: VinylPalette.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.album,
                          size: 28, color: VinylPalette.accentDim),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: thumb,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 150),
                        placeholder: (_, __) => const ColoredBox(
                            color: VinylPalette.surfaceVariant),
                        errorWidget: (_, __, ___) => const ColoredBox(
                          color: VinylPalette.surfaceVariant,
                          child: Icon(Icons.album,
                              size: 28, color: VinylPalette.accentDim),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    release?.title ?? copy.barcode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    release?.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: VinylPalette.textSecondary),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: VinylPalette.accentDim),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Превью 30 секунд и переход в Яндекс Музыку — прямо с чужой полки.
            ListenButton(
                artist: release?.artist ?? '',
                title: release?.title ?? copy.barcode),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (group.copies.length > 1)
                  Text('×${group.copies.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: VinylPalette.accent,
                          fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                FilledButton.tonalIcon(
                  onPressed: wanted || owned ? null : () => onWant(copy),
                  icon: Icon(
                      owned
                          ? Icons.check_circle
                          : wanted
                              ? Icons.check
                              : Icons.bookmark_add_outlined,
                      size: 16),
                  label: Text(owned
                      ? 'В коллекции'
                      : wanted
                          ? 'В «Хочу»'
                          : 'Хочу'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
