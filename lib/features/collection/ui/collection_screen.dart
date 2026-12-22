import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vinyl_client/features/collection/data/copies_repository.dart';

import '../../../core/theme.dart';
import '../../../core/ui/states.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/ui/login_screen.dart';
import '../../export/bloc/export_bloc.dart';
import '../../scan/ui/scan_screen.dart';
import '../bloc/collection_bloc.dart';
import '../bloc/copy_detail_bloc.dart';
import '../models/copy.dart';
import '../models/release_group.dart';
import 'copy_detail_screen.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Блоки создаёт HomeShell: статистика из «Профиля» читает тот же
    // CollectionBloc — копии не грузятся второй раз.
    return const _CollectionView();
  }
}

class _CollectionView extends StatefulWidget {
  const _CollectionView();

  @override
  State<_CollectionView> createState() => _CollectionViewState();
}

class _CollectionViewState extends State<_CollectionView> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<CollectionBloc>().add(CollectionSearchChanged(value));
    });
  }

  void _openScan() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
    if (mounted)
      context.read<CollectionBloc>().add(const CollectionRefreshed());
  }

  void _openDetail(VinylCopy copy) {
    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => CopyDetailBloc(
            repository: context.read<CopiesRepository>(),
          )..add(CopyDetailRequested(copy.id)),
          child: const CopyDetailScreen(),
        ),
      ),
    )
        .then((_) {
      if (mounted)
        context.read<CollectionBloc>().add(const CollectionRefreshed());
    });
  }

  /// Свайп вправо: подтверждение удаления копии.
  Future<void> _confirmDelete(VinylCopy copy) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить пластинку?'),
        content: Text(
            '"${copy.title.isEmpty ? (copy.barcode ?? 'без баркода') : copy.title}" '
            'будет удалена из коллекции безвозвратно.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Отмена')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Удалить',
                  style: TextStyle(color: VinylPalette.error))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<CopiesRepository>().delete(copy.id);
      if (!mounted) return;
      context.read<CollectionBloc>().add(const CollectionRefreshed());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось удалить пластинку')));
    }
  }

  /// Свайп влево: wanted ↔ owned. for_sale → wanted.
  Future<void> _toggleWanted(VinylCopy copy) async {
    final next = copy.status == 'wanted' ? 'owned' : 'wanted';
    try {
      await context.read<CopiesRepository>().update(copy.id, {'status': next});
      if (!mounted) return;
      context.read<CollectionBloc>().add(const CollectionRefreshed());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next == 'wanted'
              ? 'Перенесено в «Хочу»'
              : 'Возвращено в коллекцию')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось изменить статус')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<CollectionBloc, CollectionState>(
          builder: (context, state) {
            final n = state.copies.length;
            switch (state.filters.status) {
              case 'wanted':
                return Text(n == 0 ? 'В «Хочу»' : 'В «Хочу» · $n');
              case 'owned':
                return Text(n == 0 ? 'В коллекции' : 'В коллекции · $n');
              default:
                return Text(n == 0
                    ? 'Моя коллекция винила'
                    : 'Моя коллекция винила · $n');
            }
          },
        ),
        // Статистика переехала в «Профиль», настройки — вкладка «Профиль»;
        // в AppBar остаётся только экспорт.
        actions: [
          BlocBuilder<ExportBloc, ExportState>(
            builder: (context, exportState) {
              return IconButton(
                icon: exportState.phase == ExportPhase.running
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.table_view_outlined),
                tooltip: 'Экспорт в Excel',
                onPressed: exportState.phase == ExportPhase.running
                    ? null
                    : () => context.read<ExportBloc>().add(ExportRequested(
                        context.read<CollectionBloc>().state.copies)),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: BlocBuilder<CollectionBloc, CollectionState>(
              builder: (context, state) {
                final status = state.filters.status;
                return SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                        value: 'all',
                        label: Text('Все'),
                        icon: Icon(Icons.view_list_outlined, size: 18)),
                    ButtonSegment(
                        value: 'owned',
                        label: Text('Коллекция'),
                        icon: Icon(Icons.album_outlined, size: 18)),
                    ButtonSegment(
                        value: 'wanted',
                        label: Text('Хочу'),
                        icon: Icon(Icons.bookmark_add_outlined, size: 18)),
                  ],
                  selected: {
                    status == 'wanted'
                        ? 'wanted'
                        : status == 'owned'
                            ? 'owned'
                            : 'all'
                  },
                  showSelectedIcon: false,
                  onSelectionChanged: (sel) {
                    final s = sel.first;
                    context.read<CollectionBloc>().add(
                        CollectionStatusChanged(s == 'all' ? null : s));
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: vinylField(
                'Поиск: артист или название',
                icon: Icons.search,
                suffix: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          context
                              .read<CollectionBloc>()
                              .add(const CollectionSearchChanged(''));
                        },
                      ),
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          BlocBuilder<CollectionBloc, CollectionState>(
            builder: (context, state) {
              // Тонкий индикатор при обновлении поверх видимого списка —
              // список не мигает и не подменяется крутилкой.
              if (state.isLoading && state.copies.isNotEmpty) {
                return const LinearProgressIndicator(minHeight: 2);
              }
              return const SizedBox.shrink();
            },
          ),
          _ToolbarRow(
            onOpenFilters: () => _openFilterSheet(context),
          ),
          Expanded(
            child: BlocConsumer<CollectionBloc, CollectionState>(
              listener: (context, state) {
                final failure = state.failure;
                if (failure != null) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(failure)));
                }
              },
              builder: (context, state) {
                // Ошибка первой загрузки — заглушка вместо пустого экрана.
                if (state.phase == 'failure' && state.copies.isEmpty) {
                  // 401 — токен истёк или сброшен на сервере: логинимся заново.
                  if (state.failureCode == 401) {
                    return VinylErrorState(
                      message: 'Сессия истекла — войди заново',
                      onRetry: () => context
                          .read<CollectionBloc>()
                          .add(const CollectionRefreshed()),
                      actionLabel: 'Войти заново',
                      onAction: () async {
                        await context.read<AuthRepository>().logout();
                        if (context.mounted) {
                          final authRepo = context.read<AuthRepository>();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                                builder: (_) => LoginScreen(
                                      onLoggedIn: () =>
                                          Navigator.of(context)
                                              .pushReplacement(
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    const CollectionScreen()),
                                          ),
                                      username: authRepo.username,
                                    )),
                          );
                        }
                      },
                    );
                  }
                  return VinylErrorState(
                    message: state.failure ?? 'Неизвестная ошибка',
                    onRetry: () => context
                        .read<CollectionBloc>()
                        .add(const CollectionRefreshed()),
                    // Нет HTTP-кода — не удалось подключиться к CRM.
                    onOpenSettings: state.failureCode == null
                        ? () => Navigator.of(context).pushNamed('/settings')
                        : null,
                  );
                }
                if (state.copies.isEmpty) {
                  if (state.isLoading) return const VinylSkeletonList();
                  if (state.hasActiveFilters) {
                    return VinylEmptyState(
                      icon: Icons.search_off,
                      title: 'Ничего не найдено',
                      message: 'Попробуй изменить поиск или фильтры',
                      primaryLabel: 'Сбросить фильтры',
                      primaryIcon: Icons.filter_alt_off,
                      onPrimary: () => context.read<CollectionBloc>()
                        ..add(const CollectionSearchChanged(''))
                        ..add(const CollectionStatusChanged(null))
                        ..add(const CollectionDigitizedChanged(null))
                        ..add(const CollectionShelfChanged(null)),
                    );
                  }
                  if (state.filters.status == 'wanted') {
                    return const VinylEmptyState(
                      icon: Icons.bookmark_add_outlined,
                      title: 'В «Хочу» пусто',
                      message:
                          'Добавляйте релизы с чужих полок кнопкой «Хочу» '
                          'или переносите пластинки свайпом',
                    );
                  }
                  return VinylEmptyState(
                    icon: Icons.album,
                    title: 'Коллекция пуста',
                    message: 'Наведи камеру на штрих-код на наклейке пластинки',
                    primaryLabel: 'Сканировать пластинку',
                    primaryIcon: Icons.qr_code_scanner,
                    onPrimary: _openScan,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    context
                        .read<CollectionBloc>()
                        .add(const CollectionRefreshed());
                  },
                  child: Builder(builder: (context) {
                    // Группировка по релизу: дубликаты складываются в одну
                    // секцию с бейджем ×N, одиночки выглядят как раньше.
                    final groups = groupCopies(state.copies);
                    return ListView.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        if (group.copies.length == 1) {
                          final copy = group.copies.first;
                          return Dismissible(
                            key: ValueKey('copy-${copy.id}'),
                            background: const _SwipeBackground(
                                color: VinylPalette.error,
                                icon: Icons.delete_outline,
                                alignEnd: false),
                            secondaryBackground: const _SwipeBackground(
                                color: VinylPalette.accentDim,
                                icon: Icons.swap_horiz,
                                alignEnd: true),
                            // Не dismiss'им: действие выполняет работу, список
                            // обновится через CollectionRefreshed.
                            confirmDismiss: (direction) async {
                              if (direction == DismissDirection.startToEnd) {
                                await _confirmDelete(copy);
                              } else {
                                await _toggleWanted(copy);
                              }
                              return false;
                            },
                            child: _CopyTile(
                              copy: copy,
                              onTap: () => _openDetail(copy),
                            ),
                          );
                        }
                        return _ReleaseGroupTile(
                          group: group,
                          onTapCopy: _openDetail,
                          onSwipeDelete: _confirmDelete,
                          onSwipeToggle: _toggleWanted,
                        );
                      },
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Сканировать'),
        onPressed: _openScan,
      ),
    );
  }
}

/// Полоса чипов полок + кнопка фильтров. Полки и счётчики считаются
/// client-side из загруженного списка — без отдельных запросов.
class _ToolbarRow extends StatelessWidget {
  const _ToolbarRow({required this.onOpenFilters});

  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CollectionBloc, CollectionState>(
      builder: (context, state) {
        final shelves = <String>{
          for (final c in state.copies)
            if ((c.shelf ?? '').isNotEmpty) c.shelf!,
        }.toList()
          ..sort();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: shelves.isEmpty
                    ? const SizedBox.shrink()
                    : SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _shelfChip(
                              context,
                              label: state.hasActiveFilters
                                  ? 'Все'
                                  : 'Все · ${state.copies.length}',
                              selected: state.filters.shelf == null,
                              onTap: () => context
                                  .read<CollectionBloc>()
                                  .add(const CollectionShelfChanged(null)),
                            ),
                            for (final shelf in shelves)
                              _shelfChip(
                                context,
                                label: '$shelf · '
                                    '${state.copies.where((c) => c.shelf == shelf).length}',
                                selected: state.filters.shelf == shelf,
                                onTap: () => context
                                    .read<CollectionBloc>()
                                    .add(CollectionShelfChanged(shelf)),
                              ),
                          ],
                        ),
                      ),
              ),
              IconButton(
                icon: Icon(
                  Icons.tune,
                  size: 22,
                  color: state.hasActiveFilters
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                tooltip: 'Фильтры',
                onPressed: onOpenFilters,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _shelfChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        visualDensity: VisualDensity.compact,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

/// Обёртка над ListTile с радиокнопкой, чтобы не тащить RadioListTile
/// с дженериками nullable-значений.
class RadioGroupTile<T> extends StatelessWidget {
  const RadioGroupTile({
    super.key,
    required this.groupValue,
    required this.value,
    required this.title,
    required this.onSelected,
  });

  final T? groupValue;
  final T value;
  final Widget title;
  final void Function(T? value) onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = groupValue == value;
    return ListTile(
      title: title,
      leading: selected
          ? const Icon(Icons.radio_button_checked)
          : const Icon(Icons.radio_button_off),
      onTap: () => onSelected(value),
    );
  }
}

class _ReleaseGroupTile extends StatefulWidget {
  const _ReleaseGroupTile({
    required this.group,
    required this.onTapCopy,
    required this.onSwipeDelete,
    required this.onSwipeToggle,
  });

  final ReleaseGroup group;
  final void Function(VinylCopy) onTapCopy;
  final Future<void> Function(VinylCopy) onSwipeDelete;
  final Future<void> Function(VinylCopy) onSwipeToggle;

  @override
  State<_ReleaseGroupTile> createState() => _ReleaseGroupTileState();
}

class _ReleaseGroupTileState extends State<_ReleaseGroupTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final release = group.primary.release;
    final thumb = release?.coverThumbUrl;
    final meta = [
      release?.format,
      release?.color,
      if ((release?.year ?? '').isNotEmpty) release!.year!,
    ]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' · ');

    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Hero(
                    tag: 'vinyl-cover-${group.primary.id}',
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
                              fadeInDuration:
                                  const Duration(milliseconds: 150),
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
                          release?.title ?? group.primary.barcode,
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
                              ?.copyWith(
                                  color: VinylPalette.textSecondary),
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: VinylPalette.accentDim,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '×${group.copies.length}',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                              color: VinylPalette.textPrimary,
                              fontWeight: FontWeight.w700),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.expand_more,
                        size: 20, color: VinylPalette.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              children: [
                for (final (index, copy) in group.copies.indexed)
                  _InstanceRow(
                    copy: copy,
                    index: index,
                    onTap: () => widget.onTapCopy(copy),
                    onDelete: widget.onSwipeDelete,
                    onToggle: widget.onSwipeToggle,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InstanceRow extends StatelessWidget {
  const _InstanceRow({
    required this.copy,
    required this.index,
    required this.onTap,
    required this.onDelete,
    required this.onToggle,
  });

  final VinylCopy copy;
  final int index;
  final VoidCallback onTap;
  final Future<void> Function(VinylCopy) onDelete;
  final Future<void> Function(VinylCopy) onToggle;

  @override
  Widget build(BuildContext context) {
    final details = [
      if ((copy.shelf ?? '').isNotEmpty) 'полка ${copy.shelf}',
      if (copy.conditionMedia != null || copy.conditionSleeve != null)
        '${copy.conditionMedia ?? '—'}/${copy.conditionSleeve ?? '—'}',
    ].join(' · ');

    return Dismissible(
      key: ValueKey('copy-${copy.id}'),
      background: const _SwipeBackground(
          color: VinylPalette.error,
          icon: Icons.delete_outline,
          alignEnd: false),
      secondaryBackground: const _SwipeBackground(
          color: VinylPalette.accentDim,
          icon: Icons.swap_horiz,
          alignEnd: true),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await onDelete(copy);
        } else {
          await onToggle(copy);
        }
        return false;
      },
      child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: VinylPalette.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text('${index + 1}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: VinylPalette.accent,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                details.isEmpty ? 'без полки' : details,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: VinylPalette.textPrimary),
              ),
            ),
            const SizedBox(width: 8),
            _StatusChip(status: copy.status),
            if (copy.digitized) ...[
              const SizedBox(width: 6),
              const Icon(Icons.graphic_eq,
                  size: 16, color: VinylPalette.accent),
            ],
          ],
        ),
      ),
      ),
    );
  }
}

/// Фон свайпа: сплошная плашка с иконкой на стороне начала движения.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.alignEnd,
  });

  final Color color;
  final IconData icon;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(icon, color: VinylPalette.textPrimary),
    );
  }
}

class _CopyTile extends StatelessWidget {
  const _CopyTile({required this.copy, required this.onTap});

  final VinylCopy copy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumb = copy.release?.coverThumbUrl;
    final release = copy.release;
    final meta = [
      release?.format,
      release?.color,
      if ((copy.shelf ?? '').isNotEmpty) 'полка ${copy.shelf}',
    ]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' · ');

    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              // Hero — плавный переход обложки в полноэкранный просмотр.
              Hero(
                tag: 'vinyl-cover-${copy.id}',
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
                          placeholder: (_, __) =>
                              const ColoredBox(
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
                      copy.title.isEmpty ? copy.barcode : copy.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      copy.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: VinylPalette.textSecondary),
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
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _StatusChip(status: copy.status),
                  if (copy.digitized) ...[
                    const SizedBox(height: 4),
                    const Icon(Icons.graphic_eq,
                        size: 16, color: VinylPalette.success),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Цветной бейдж статуса: owned — зелёный, for_sale — янтарный, wanted — голубой.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  static const _labels = {
    'owned': 'В коллекции',
    'for_sale': 'На продажу',
    'wanted': 'Хочу',
  };

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'owned' => const Color(0xFF7BC47F),
      'for_sale' => const Color(0xFFF2A65A),
      'wanted' => const Color(0xFF82B1FF),
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        _labels[status] ?? status,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

void _openFilterSheet(BuildContext context) {
  final bloc = context.read<CollectionBloc>();
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      return SafeArea(
        child: BlocProvider.value(
          value: bloc,
          child: BlocBuilder<CollectionBloc, CollectionState>(
            builder: (context, state) {
              return ListView(
                shrinkWrap: true,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Фильтры'),
                  ),
                  RadioGroupTile<String>(
                    groupValue: state.filters.status,
                    value: "",
                    title: const Text('Статус: любой'),
                    onSelected: (v) => bloc.add(CollectionStatusChanged(v)),
                  ),
                  ...VinylCopy.statuses.map(
                    (s) => RadioGroupTile<String>(
                      groupValue: state.filters.status,
                      value: s,
                      title: Text('Статус: $s'),
                      onSelected: (v) => bloc.add(CollectionStatusChanged(v)),
                    ),
                  ),
                  const Divider(),
                  RadioGroupTile<bool>(
                    groupValue: state.filters.digitized,
                    value: false,
                    title: const Text('Оцифровка: любая'),
                    onSelected: (v) =>
                        bloc.add(CollectionDigitizedChanged(v)),
                  ),
                  RadioGroupTile<bool>(
                    groupValue: state.filters.digitized,
                    value: true,
                    title: const Text('Оцифровано: да'),
                    onSelected: (v) =>
                        bloc.add(CollectionDigitizedChanged(v)),
                  ),
                  RadioGroupTile<bool>(
                    groupValue: state.filters.digitized,
                    value: false,
                    title: const Text('Оцифровано: нет'),
                    onSelected: (v) =>
                        bloc.add(CollectionDigitizedChanged(v)),
                  ),
                  const Divider(),
                  ListTile(
                    title: Text(state.filters.shelf?.isNotEmpty ?? false
                        ? 'Полка: ${state.filters.shelf} (сменить)'
                        : 'Полка: любая (указать)'),
                    onTap: () async {
                      final controller = TextEditingController(
                          text: state.filters.shelf ?? '');
                      final result = await showDialog<String>(
                        context: sheetContext,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Полка'),
                          content: TextField(
                            controller: controller,
                            autofocus: true,
                            decoration: const InputDecoration(
                                hintText: 'Например: A'),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, ''),
                              child: const Text('Сбросить'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(
                                  dialogContext, controller.text),
                              child: const Text('ОК'),
                            ),
                          ],
                        ),
                      );
                      if (result != null && sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                        bloc.add(CollectionShelfChanged(result));
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
