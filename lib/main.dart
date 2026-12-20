import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/api_client.dart';
import 'core/theme.dart' show buildVinylTheme, VinylPalette;
import 'features/auth/data/auth_repository.dart';
import 'features/auth/ui/login_screen.dart';
import 'features/collection/bloc/collection_bloc.dart';
import 'features/collection/data/copies_repository.dart';
import 'features/collection/ui/collection_screen.dart';
import 'features/export/bloc/export_bloc.dart';
import 'features/search/ui/search_screen.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/ui/settings_screen.dart';
import 'features/shelf/data/shelf_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsRepository.load();
  runApp(VinylApp(settings: settings));
}

class VinylApp extends StatelessWidget {
  const VinylApp({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) {
    // baseUrlProvider и токен — функции: смена адреса/лог-ина подхватывается
    // на каждом запросе без пересоздания репозиториев.
    final api = ApiClient(
      baseUrlProvider: () => settings.crmBaseUrl,
      authTokenProvider: () => settings.authToken,
    );
    final copiesRepository = CopiesRepository(api);
    final authRepository = AuthRepository(api, settings);
    final shelfRepository = ShelfRepository(api);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: copiesRepository),
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: shelfRepository),
      ],
      // Провайдеры стоят ВЫШЕ MaterialApp — значит, видны во всех маршрутах:
      // home, /settings и любых Navigator.push, включая ScanScreen.
      child: MaterialApp(
        title: 'Vinyl Catalog',
        theme: buildVinylTheme(),
        routes: {
          '/settings': (_) => SettingsScreen(settings: settings),
        },
        // Нет токена — сначала вход/регистрация. Навигацию после логина
        // LoginScreen делает сам: context здесь стоит выше Navigator,
        // Navigator.of(context) отсюда не работает.
        home: authRepository.isLoggedIn
            ? HomeShell(settings: settings)
            : LoginScreen(username: authRepository.username),
      ),
    );
  }
}

/// Три вкладки как в Discogs: коллекция, поиск полок, профиль.
/// IndexedStack сохраняет состояние каждой вкладки между переключениями.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.settings});

  final SettingsRepository settings;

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
          SettingsScreen(settings: widget.settings),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: VinylPalette.surface,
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
