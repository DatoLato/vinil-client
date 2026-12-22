import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vinyl_client/core/theme.dart';
import 'package:vinyl_client/core/ui/states.dart';

import '../../shelf/data/shelf_repository.dart';
import '../../shelf/ui/public_shelf_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<ShelfPreview> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(q));
  }

  Future<void> _search(String q) async {
    final repo = context.read<ShelfRepository>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shelves = await repo.searchShelves(q);
      if (!mounted) return;
      setState(() {
        _results = shelves;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _copiesLabel(int n) {
    final mod10 = n % 10, mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return '$n пластинка';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14))
      return '$n пластинки';
    return '$n пластинок';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Поиск полок')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              decoration: vinylField('Имя пользователя, например @valeriy',
                  icon: Icons.search),
            ),
          ),
          Expanded(
            child: _loading
                ? const VinylSkeletonList(itemCount: 8)
                : _error != null
                    ? VinylErrorState(
                        message: _error!,
                        onRetry: () => _search(_controller.text))
                    : _results.isEmpty
                        ? const VinylEmptyState(
                            icon: Icons.person_search,
                            title: 'Полок не нашлось',
                            message:
                                'Таких пользователей нет, либо их полки ещё не открыты')
                        : RefreshIndicator(
                            onRefresh: () async {
                              await _search(_controller.text);
                            },
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: _results.length,
                              itemBuilder: (context, i) {
                              final shelf = _results[i];
                              return Card(
                                color: VinylPalette.surface,
                                elevation: 0,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: VinylPalette.accentDim,
                                    child: Text(
                                      shelf.username.isEmpty
                                          ? '?'
                                          : shelf.username[0].toUpperCase(),
                                      style: const TextStyle(
                                          color: VinylPalette.textPrimary,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text('@${shelf.username}',
                                      style: const TextStyle(
                                          color: VinylPalette.textPrimary,
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text(_copiesLabel(shelf.copies),
                                      style: const TextStyle(
                                          color: VinylPalette.textSecondary)),
                                  trailing: const Icon(Icons.chevron_right,
                                      color: VinylPalette.textSecondary),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PublicShelfScreen(
                                          username: shelf.username),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          ),
          ),
        ],
      ),
    );
  }
}
