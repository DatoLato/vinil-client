import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/api_client.dart';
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
    // baseUrlProvider — функция: смена адреса в настройках подхватывается
    // на каждом запросе без пересоздания репозиториев.
    final api = ApiClient(baseUrlProvider: () => settings.crmBaseUrl);
    final copiesRepository = CopiesRepository(api);

    return RepositoryProvider.value(
      value: copiesRepository,
      // Провайдер стоит ВЫШЕ MaterialApp — значит, виден во всех маршрутах:
      // home, /settings и любых Navigator.push, включая ScanScreen.
      child: MaterialApp(
        title: 'Vinyl Catalog',
        theme: ThemeData(
          colorSchemeSeed: Colors.deepPurple,
          useMaterial3: true,
        ),
        routes: {
          '/settings': (_) => SettingsScreen(settings: settings),
        },
        home: const CollectionScreen(),
      ),
    );
  }
}
