import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../collection/ui/collection_screen.dart';
import '../data/auth_repository.dart';

/// Вход и регистрация в одном экране: переключатель режимов сверху.
/// После успеха вызывающая сторона строит основной экран.
class LoginScreen extends StatefulWidget {
  /// Если onLoggedIn не передан, экран сам открывает CollectionScreen:
  /// контекст вызывающей стороны может оказаться выше Navigator
  /// (как в main.dart), и переход оттуда не сработает.
  const LoginScreen({super.key, this.onLoggedIn, required this.username});

  final VoidCallback? onLoggedIn;
  final String username;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _username =
      TextEditingController(text: widget.username ?? '');
  final _password = TextEditingController();
  bool _isRegister = false;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthRepository auth) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_isRegister) {
        await auth.register(_username.text, _password.text);
      } else {
        await auth.login(_username.text, _password.text);
      }
      if (!mounted) return;
      if (widget.onLoggedIn != null) {
        widget.onLoggedIn!();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const CollectionScreen()),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.friendly)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthRepository>();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isRegister ? 'Регистрация' : 'Вход'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.album, size: 72, color: VinylPalette.accent),
                const SizedBox(height: 8),
                Text(
                  'Vinyl Catalog',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  _isRegister
                      ? 'Первый зарегистрированный забирает существующую коллекцию'
                      : 'Коллекция живёт на сервере CRM',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VinylPalette.textSecondary),
                ),
                const SizedBox(height: 24),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Вход')),
                    ButtonSegment(value: true, label: Text('Регистрация')),
                  ],
                  selected: {_isRegister},
                  onSelectionChanged: (selection) =>
                      setState(() => _isRegister = selection.first),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _username,
                  decoration: vinylField(
                    'Логин (латиница, 3–32)',
                    icon: Icons.person_outline,
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  decoration: vinylField('Пароль (минимум 8 символов)',
                      icon: Icons.lock_outline),
                  obscureText: true,
                  onSubmitted: (_) => _submit(auth),
                ),
                const SizedBox(height: 20),
                _busy
                    ? const Center(child: CircularProgressIndicator())
                    : FilledButton.icon(
                        onPressed: () => _submit(auth),
                        icon: Icon(
                            _isRegister ? Icons.person_add_alt_1 : Icons.login),
                        label: Text(_isRegister ? 'Создать аккаунт' : 'Войти'),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
