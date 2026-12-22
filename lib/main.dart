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
    final feedRepository = FeedRepository(api);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: copiesRepository),
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: shelfRepository),
        RepositoryProvider.value(value: feedRepository),
      ],
      // Провайдеры стоят ВЫШЕ MaterialApp — значит, видны во всех маршрутах:
      // home, /settings и любых Navigator.push, включая ScanScreen.
      child: MaterialApp(
        title: 'Vinyl Catalog',
        theme: buildVinylTheme(),
        routes: {
          '/settings': (_) => const SettingsScreen(),
        },
        // Нет токена — сначала вход/регистрация. Навигацию после логина
        // LoginScreen делает сам: context здесь стоит выше Navigator,
        // Navigator.of(context) отсюда не работает.
        home: authRepository.isLoggedIn
            ? const HomeShell()
            : LoginScreen(username: authRepository.username),
      ),
    );
  }
}
