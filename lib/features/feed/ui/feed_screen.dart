import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../../core/ui/states.dart';
import '../../shelf/ui/public_shelf_screen.dart';
import '../data/feed_repository.dart';

/// Относительное время: «только что», «5 мин назад», «3 ч назад», «2 д назад».
String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'только что';
  if (d.inMinutes < 60) return '${d.inMinutes} мин назад';
  if (d.inHours < 24) return '${d.inHours} ч назад';
  return '${d.inDays} д назад';
}

/// Четвёртый таб «Лента»: события тех, на кого подписан пользователь.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<FeedItem>? _items;
  String? _error;
  bool _loading = true;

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
      final items = await context.read<FeedRepository>().feed();
      if (!mounted) return;
      setState(() {
        _items = items;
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
        _error = 'не удалось загрузить ленту';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Лента')),
      body: _loading
          ? const VinylSkeletonList(itemCount: 8)
          : _error != null
              ? VinylErrorState(message: _error!, onRetry: _load)
              : items!.isEmpty
                  ? const VinylEmptyState(
                      icon: Icons.rss_feed,
                      title: 'Лента пуста',
                      message:
                          'Подпишитесь на чьи-нибудь полки во вкладке «Поиск»')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: items.length,
                        itemBuilder: (context, i) => _FeedTile(item: items[i]),
                      ),
                    ),
    );
  }
}

class _FeedTile extends StatelessWidget {
  const _FeedTile({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final thumb = item.coverThumbUrl;
    final isAdded = item.type == 'ADDED';
    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => PublicShelfScreen(username: item.username)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
          children: [
            thumb == null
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
                      placeholder: (_, __) =>
                          const ColoredBox(color: VinylPalette.surfaceVariant),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: VinylPalette.surfaceVariant,
                        child: Icon(Icons.album,
                            size: 28, color: VinylPalette.accentDim),
                      ),
                    ),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: Theme.of(context).textTheme.titleSmall,
                      children: [
                        TextSpan(
                            text: '@${item.username} ',
                            style: const TextStyle(
                                color: VinylPalette.accent,
                                fontWeight: FontWeight.w700)),
                        TextSpan(
                            text: isAdded ? 'добавил' : 'хочет',
                            style: const TextStyle(
                                color: VinylPalette.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.artist.isEmpty ? item.title : item.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _ago(item.createdAt),
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: VinylPalette.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(isAdded ? Icons.library_music : Icons.bookmark_add_outlined,
                size: 20, color: VinylPalette.accentDim),
          ],
        ),
      ),
      ),
    );
  }
}
