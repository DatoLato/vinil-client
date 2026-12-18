import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/ui/login_screen.dart';
import 'features/collection/data/copies_repository.dart';
import 'features/collection/ui/collection_screen.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/ui/settings_screen.dart';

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

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: copiesRepository),
        RepositoryProvider.value(value: authRepository),
      ],
      // Провайдеры стоят ВЫШЕ MaterialApp — значит, видны во всех маршрутах:
      // home, /settings и любых Navigator.push, включая ScanScreen.
      child: MaterialApp(
        title: 'Vinyl Catalog',
        theme: buildVinylTheme(),
        routes: {
          '/settings': (_) => SettingsScreen(settings: settings),
        },
        // Нет токена — сначала вход/регистрация.
        home: authRepository.isLoggedIn
            ? CollectionScreen()
            : LoginScreen(
                onLoggedIn: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => CollectionScreen()),
                ),
                username: authRepository.username,
              ),
      ),
    );
  }
}
