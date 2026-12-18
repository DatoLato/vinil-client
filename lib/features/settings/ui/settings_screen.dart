import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  Future<void> _logout() async {
    await context.read<AuthRepository>().logout();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      // onLoggedIn не передаём: LoginScreen сам откроет коллекцию
      // контекстом, живущим внутри Navigator.
      builder: (_) => LoginScreen(
        username: context.read<AuthRepository>().username,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
