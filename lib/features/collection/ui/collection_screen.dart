import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vinyl_client/features/collection/data/copies_repository.dart';

import '../../export/bloc/export_bloc.dart';
import '../../scan/ui/scan_screen.dart';
import '../bloc/collection_bloc.dart';
import '../bloc/copy_detail_bloc.dart';
import '../models/copy.dart';
import 'copy_detail_screen.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CollectionBloc(
            repository: context.read<CopiesRepository>(),
          )..add(const CollectionRequested()),
        ),
        BlocProvider(create: (_) => ExportBloc()),
      ],
      child: const _CollectionView(),
    );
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

  void _onArtistChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<CollectionBloc>().add(CollectionArtistChanged(value));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Моя коллекция винилла'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Настройки',
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
          ),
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
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск по артисту',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: const OutlineInputBorder(),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context
                              .read<CollectionBloc>()
                              .add(const CollectionArtistChanged(''));
                        },
                      ),
              ),
              onChanged: _onArtistChanged,
            ),
          ),
          const _FilterBar(),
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
                if (state.copies.isEmpty && state.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    context
                        .read<CollectionBloc>()
                        .add(const CollectionRefreshed());
                  },
                  child: state.copies.isEmpty
                      ? _EmptyView(state: state)
                      : ListView.builder(
                          itemCount: state.copies.length,
                          itemBuilder: (context, index) {
                            final copy = state.copies[index];
                            return _CopyTile(
                              copy: copy,
                              onTap: () => _openDetail(copy),
                            );
                          },
                        ),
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

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.state});

  final CollectionState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 64),
        Icon(
          Icons.album,
          size: 64,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            state.phase == 'failure'
                ? 'Не удалось загрузить коллекцию'
                : 'Пусто. Отсканируй первую пластинку',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CollectionBloc, CollectionState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              const Icon(Icons.tune, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _openFilterSheet(context),
                  child: Text(
                    _filtersLabel(state),
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              if (state.hasActiveFilters)
                IconButton(
                  icon: const Icon(Icons.filter_alt_off, size: 20),
                  tooltip: 'Сбросить фильтры',
                  onPressed: () => context.read<CollectionBloc>()
                    ..add(const CollectionStatusChanged(null))
                    ..add(const CollectionDigitizedChanged(null))
                    ..add(const CollectionShelfChanged(null)),
                ),
            ],
          ),
        );
      },
    );
  }

  String _filtersLabel(CollectionState state) {
    final parts = <String>[];
    if (state.filters.status?.isNotEmpty ?? false)
      parts.add(state.filters.status!);
    if (state.filters.digitized != null) {
      parts.add(state.filters.digitized! ? 'оцифровано' : 'не оцифровано');
    }
    if (state.filters.shelf?.isNotEmpty ?? false) {
      parts.add('полка ${state.filters.shelf}');
    }
    return parts.isEmpty
        ? 'Фильтры: статус, оцифровка, полка'
        : parts.join(' · ');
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

class _CopyTile extends StatelessWidget {
  const _CopyTile({required this.copy, required this.onTap});

  final VinylCopy copy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumb = copy.release?.coverThumbUrl;
    return ListTile(
      onTap: onTap,
      leading: thumb == null
          ? const Icon(Icons.album, size: 40)
          : ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                thumb,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.album, size: 40),
              ),
            ),
      title: Text(
        copy.title.isEmpty ? copy.barcode : copy.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [copy.artist, copy.release?.format, copy.shelf]
            .whereType<String>()
            .where((s) => s.isNotEmpty)
            .join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (copy.digitized)
            const Icon(Icons.graphic_eq, size: 16, color: Colors.green),
          Text(copy.status, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
