import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/copy.dart';
import '../stats/collection_stats.dart';

/// Полноэкранная статистика по текущему списку копий (обычно — по фильтру).
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.copies, this.filtered = false});

  final List<VinylCopy> copies;

  /// true — список пришёл с активными фильтрами: предупредим, что цифры
  /// относятся только к отфильтрованной части коллекции.
  final bool filtered;

  static const _statusLabels = {
    'owned': 'В коллекции',
    'for_sale': 'На продажу',
    'wanted': 'Хочу',
  };

  @override
  Widget build(BuildContext context) {
    final stats = CollectionStats.compute(copies);
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Показана статистика по активным фильтрам — '
                'сбрось их, чтобы увидеть всю коллекцию',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: VinylPalette.accentDim),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _BigCard(
                    value: stats.copiesCount, label: 'экземпляров'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BigCard(
                    value: stats.uniqueReleases, label: 'релизов'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BigCard(
                  value: stats.duplicates,
                  label: 'дубликатов',
                  muted: stats.duplicates == 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (copies.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Пока нечего показывать',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: VinylPalette.textSecondary),
                ),
              ),
            )
          else ...[
            _SectionCard(
              title: 'Статусы',
              total: stats.copiesCount,
              entries: stats.byStatus.entries.toList(),
              labels: _statusLabels,
            ),
            _SectionCard(
              title: 'Оцифровка',
              total: stats.copiesCount,
              entries: [
                MapEntry('оцифровано', stats.digitizedCount),
                MapEntry(
                    'не оцифровано', stats.copiesCount - stats.digitizedCount),
              ],
            ),
            _SectionCard(
                title: 'Полки', total: stats.copiesCount, entries: stats.byShelf.entries.toList()),
            _SectionCard(
                title: 'Формат', total: stats.copiesCount, entries: stats.byFormat.entries.toList()),
            _SectionCard(
                title: 'Страна', total: stats.copiesCount, entries: stats.byCountry.entries.toList()),
            _SectionCard(
                title: 'Цвет', total: stats.copiesCount, entries: stats.byColor.entries.toList()),
            _SectionCard(
              title: 'Топ артистов',
              total: stats.copiesCount,
              entries: stats.topArtists,
            ),
            if (stats.totalPurchasePrice > 0)
              Card(
                color: VinylPalette.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.payments_outlined,
                          color: VinylPalette.accent, size: 22),
                      const SizedBox(width: 10),
                      Text('Сумма покупок',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color: VinylPalette.textSecondary)),
                      const Spacer(),
                      Text(
                        stats.totalPurchasePrice
                                .toStringAsFixed(2)
                                .replaceAll('.', ',') +
                            ' ₽',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({required this.value, required this.label, this.muted = false});

  final int value;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: muted
                        ? VinylPalette.textSecondary
                        : VinylPalette.accent,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: VinylPalette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.total,
    required this.entries,
    this.labels,
  });

  final String title;
  final int total;
  final List<MapEntry<String, int>> entries;
  final Map<String, String>? labels;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return Card(
      color: VinylPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: VinylPalette.textPrimary,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 130,
                      child: Text(
                        labels?[e.key] ?? e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: VinylPalette.textPrimary),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text('${e.value}',
                          textAlign: TextAlign.right,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: VinylPalette.textSecondary,
                                  fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: total > 0 ? e.value / total : 0,
                          minHeight: 5,
                          backgroundColor: VinylPalette.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation(
                              VinylPalette.accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
