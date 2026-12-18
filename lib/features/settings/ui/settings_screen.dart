import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vinyl_client/features/collection/ui/collection_screen.dart';

import '../../../core/config.dart';
import '../../../core/theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/ui/login_screen.dart';
import '../data/settings_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _crmController =
      TextEditingController(text: widget.settings.crmBaseUrl);

  Future<void> _logout() async {
    await context.read<AuthRepository>().logout();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => LoginScreen(
        onLoggedIn: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const CollectionScreen()),
        ),
        username: context.read<AuthRepository>().username,
      ),
    ));
  }

  @override
  void dispose() {
    _crmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('CRM (Spring Boot)',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          TextField(
            controller: _crmController,
            decoration: InputDecoration(
              hintText: AppConfig.defaultCrmBaseUrl,
              helperText:
                  'Для Android-эмулятора 10.0.2.2 = localhost компьютера',
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              await widget.settings.setCrmBaseUrl(_crmController.text);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Сохранено')),
                );
              }
            },
            icon: const Icon(Icons.save),
            label: const Text('Сохранить'),
          ),
          const SizedBox(height: 32),
          Text('Аккаунт', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading:
                const Icon(Icons.person_outline, color: VinylPalette.accentDim),
            title: Text(
              context.watch<AuthRepository>().username.isEmpty
                  ? 'Вход не выполнен'
                  : context.watch<AuthRepository>().username,
            ),
            trailing: TextButton(
              onPressed: _logout,
              child: const Text('Выйти'),
            ),
          ),
        ],
      ),
    );
  }
}
