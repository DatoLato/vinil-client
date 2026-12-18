import 'package:flutter/material.dart';

import '../theme.dart';

/// Скелетон списка на время первой загрузки — вместо безликой крутилки.
class VinylSkeletonList extends StatelessWidget {
  const VinylSkeletonList({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: itemCount,
      itemBuilder: (context, _) => const _SkeletonCard(),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: VinylPalette.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(widthFactor: 0.55),
                  SizedBox(height: 8),
                  _Bar(widthFactor: 0.35),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
        widthFactor: widthFactor,
        alignment: Alignment.centerLeft,
        child: Container(
          height: 12,
          decoration: BoxDecoration(
            color: VinylPalette.surfaceVariant,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      );
}

/// Пустое состояние с опциональной кнопкой-действием.
class VinylEmptyState extends StatelessWidget {
  const VinylEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.primaryLabel,
    this.primaryIcon,
    this.onPrimary,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onPrimary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: VinylPalette.accentDim),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: VinylPalette.textSecondary),
              ),
            ],
            if (primaryLabel != null && onPrimary != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onPrimary,
                icon: Icon(primaryIcon ?? Icons.arrow_forward),
                label: Text(primaryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ошибка загрузки: человеческий текст + «Повторить»,
/// для сетевых проблем — «Настройки», для 401 — своя кнопка.
class VinylErrorState extends StatelessWidget {
  const VinylErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.onOpenSettings,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSettings;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: VinylPalette.error),
            const SizedBox(height: 12),
            Text('Не удалось загрузить коллекцию',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: VinylPalette.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
            if (onOpenSettings != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Открыть настройки'),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.login),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
