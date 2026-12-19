import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../collection/data/copies_repository.dart';
import '../../collection/models/copy.dart';
import '../../collection/models/release_group.dart';
import '../../../core/ui/states.dart';
import '../../../core/api_client.dart';
import '../data/shelf_repository.dart';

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

  /// discogs_id релизов, которые уже добавлены в «Хочу» в этой сессии.
  final Set<String> _added = {};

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
      if (!mounted) return;
      setState(() {
        _copies = copies;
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
      await context.read<CopiesRepository>().addWanted(int.parse(id));
      if (!mounted) return;
      setState(() => _added.add(id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавлено в «Хочу»')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Полка ${widget.username}')),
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
                          ),
                        );
                      }),
                    ),
    );
  }
}

class _PublicTile extends StatelessWidget {
  const _PublicTile(
      {required this.group, required this.onWant, required this.added});

  final ReleaseGroup group;
  final void Function(VinylCopy) onWant;
  final Set<String> added;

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
    final wanted = added.contains(releaseId) || copy.status == 'wanted';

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
                  onPressed: wanted ? null : () => onWant(copy),
                  icon: Icon(wanted ? Icons.check : Icons.bookmark_add_outlined,
                      size: 16),
                  label: Text(wanted ? 'В «Хочу»' : 'Хочу'),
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
