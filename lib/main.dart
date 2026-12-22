import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/ui/login_screen.dart';
import 'features/collection/data/copies_repository.dart';
import 'features/feed/data/feed_repository.dart';
import 'features/home/ui/home_shell.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/ui/settings_screen.dart';
import 'features/shelf/data/shelf_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsRepository.load();
  runApp(VinylApp(settings: settings));
}

class VinylApp extends StatefulWidget {
  const VinylApp({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  State<VinylApp> createState() => _VinylAppState();
}

class _VinylAppState extends State<VinylApp> {
  late final ApiClient _api;
  late final CopiesRepository _copiesRepository;
  late final AuthRepository _authRepository;
  late final ShelfRepository _shelfRepository;
  late final FeedRepository _feedRepository;

  @override
  void initState() {
    super.initState();
    // baseUrlProvider и токен — функции: смена адреса/лог-ина подхватывается
    // на каждом запросе без пересоздания репозиториев.
    _api = ApiClient(
      baseUrlProvider: () => widget.settings.crmBaseUrl,
      authTokenProvider: () => widget.settings.authToken,
    );
    _copiesRepository = CopiesRepository(_api);
    _authRepository = AuthRepository(_api, widget.settings);
    _shelfRepository = ShelfRepository(_api);
    _feedRepository = FeedRepository(_api);
    VinylPalette.setAmoled(widget.settings.amoled);
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _copiesRepository),
        RepositoryProvider.value(value: _authRepository),
        RepositoryProvider.value(value: _shelfRepository),
        RepositoryProvider.value(value: _feedRepository),
      ],
      // Провайдеры стоят ВЫШЕ MaterialApp — значит, видны во всех маршрутах:
      // home, /settings и любых Navigator.push, включая ScanScreen.
      // Слушаем themeChanged: переключение AMOLED перестраивает MaterialApp
      // на ходу, без перезапуска приложения.
      child: ListenableBuilder(
        listenable: VinylPalette.themeChanged,
        builder: (context, _) => MaterialApp(
          title: 'Vinyl Catalog',
          theme: buildVinylTheme(amoled: VinylPalette.amoled),
          routes: {
            '/settings': (_) => const SettingsScreen(),
          },
          // Нет токена — сначала вход/регистрация. Навигацию после логина
          // LoginScreen делает сам: context здесь стоит выше Navigator,
          // Navigator.of(context) отсюда не работает.
          home: _authRepository.isLoggedIn
              ? const HomeShell()
              : LoginScreen(username: _authRepository.username),
        ),
      ),
    );
  }
}
