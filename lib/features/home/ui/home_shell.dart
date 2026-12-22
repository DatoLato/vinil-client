import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme.dart';
import '../../collection/bloc/collection_bloc.dart';
import '../../collection/data/copies_repository.dart';
import '../../collection/ui/collection_screen.dart';
import '../../export/bloc/export_bloc.dart';
import '../../feed/ui/feed_screen.dart';
import '../../search/ui/search_screen.dart';
import '../../settings/ui/settings_screen.dart';

/// Вкладки как в Discogs: коллекция, поиск полок, лента подписок, профиль.
/// IndexedStack сохраняет состояние каждой вкладки между переключениями.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // Блоки коллекции живут здесь, а не внутри CollectionScreen: IndexedStack
    // держит вкладки sibling'ами, и статистике из «Профиля» нужен тот же
    // CollectionBloc (список копий без повторной загрузки).
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CollectionBloc(
            repository: context.read<CopiesRepository>(),
          )..add(const CollectionRequested()),
        ),
        BlocProvider(create: (_) => ExportBloc()),
      ],
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            const CollectionScreen(),
            const SearchScreen(),
            const FeedScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          // В AMOLED-режиме навбар становится чёрным вместе с темой.
          backgroundColor: Theme.of(context).colorScheme.surface,
          indicatorColor: VinylPalette.accentDim,
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.album_outlined),
              selectedIcon: Icon(Icons.album),
              label: 'Коллекция',
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.search),
              label: 'Поиск',
            ),
            NavigationDestination(
              icon: Icon(Icons.rss_feed_outlined),
              selectedIcon: Icon(Icons.rss_feed),
              label: 'Лента',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Профиль',
            ),
          ],
        ),
      ),
    );
  }
}
