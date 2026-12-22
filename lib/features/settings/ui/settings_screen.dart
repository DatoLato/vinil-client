import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../collection/bloc/collection_bloc.dart';
import '../../collection/ui/stats_screen.dart';
import 'package:vinyl_client/core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/ui/login_screen.dart';
import '../data/settings_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.settings});

  final SettingsRepository? settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _isPublic;
  bool _busy = false;
  SettingsRepository? _localSettings;

  @override
  void initState() {
    super.initState();
    _loadPublic();
    _ensureSettings();
  }

  /// Настройки приходят сверху при логине; на маршруте /settings их может
  /// не быть — тогда читаем хранилище напрямую один раз.
  Future<void> _ensureSettings() async {
    if (widget.settings != null || _localSettings != null) return;
    _localSettings = await SettingsRepository.load();
    if (mounted) setState(() {});
  }

  Future<void> _loadPublic() async {
    if (context.read<AuthRepository>().isLoggedIn) {
      try {
        final me = await context.read<AuthRepository>().getMe();
        if (!mounted) return;
        setState(() => _isPublic = me.isPublic);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isPublic = null);
      }
    }
  }

  Future<void> _togglePublic(bool value) async {
    setState(() => _busy = true);
    try {
      final me = await context.read<AuthRepository>().setPublic(value);
      if (!mounted) return;
      setState(() => _isPublic = me.isPublic);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(e is ApiException ? e.friendly : 'не удалось изменить')));
      setState(() => _isPublic = null);
      _loadPublic();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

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
          if (context.watch<AuthRepository>().isLoggedIn) ...[
            const SizedBox(height: 16),
            Text('Публичная полка',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Открыть мою коллекцию'),
              subtitle: Text('Любой сможет посмотреть её по имени '
                  '@${context.watch<AuthRepository>().username}'),
              value: _isPublic ?? false,
              onChanged: _busy ? null : _togglePublic,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Чёрный фон (AMOLED)'),
              subtitle: const Text('Экономит батарею OLED-экранов'),
              value: VinylPalette.amoled,
              onChanged: (v) {
                VinylPalette.setAmoled(v);
                final repo = widget.settings ?? _localSettings;
                repo?.setAmoled(v);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.insights, color: VinylPalette.accentDim),
              title: const Text('Статистика'),
              subtitle: const Text('Метрики, полки, топ артистов'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StatsScreen(
                    copies: context.read<CollectionBloc>().state.copies,
                    filtered: false,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
