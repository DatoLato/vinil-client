import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/copy.dart';
import '../stats/collection_stats.dart';

/// Сворачиваемая панель статистики над списком. Считается по текущему
/// (возможно, отфильтрованному) списку копий.
class StatsPanel extends StatefulWidget {
  const StatsPanel({super.key, required this.copies});

  final List<VinylCopy> copies;

  @override
  State<StatsPanel> createState() => _StatsPanelState();
}

class _StatsPanelState extends State<StatsPanel> {
  bool _expanded = false;

  static const _statusLabels = {
    'owned': 'В коллекции',
    'for_sale': 'На продажу',
    'wanted': 'Хочу',
  };

  @override
  Widget build(BuildContext context) {
    final stats = CollectionStats.compute(widget.copies);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Card(
        color: VinylPalette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Metric(value: stats.copiesCount, label: 'экземпляров'),
                    const SizedBox(width: 20),
                    _Metric(value: stats.uniqueReleases, label: 'релизов'),
                    const SizedBox(width: 20),
                    _Metric(
                      value: stats.duplicates,
                      label: 'дубликатов',
                      muted: stats.duplicates == 0,
                    ),
                    const Spacer(),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(
                        Icons.expand_more,
                        size: 20,
                        color: VinylPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 180),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _row(
                          'Статусы',
                          stats.byStatus,
                          labels: _statusLabels,
                        ),
                        if (stats.copiesCount > 0)
                          _single('Оцифровано',
                              '${stats.digitizedCount} из ${stats.copiesCount}'),
                        _row('Полки', stats.byShelf),
                        _row('Формат', stats.byFormat, limit: 3),
                        _row('Страна', stats.byCountry, limit: 3),
                        _row('Цвет', stats.byColor, limit: 3),
                        _row(
                          'Топ артистов',
                          {
                            for (final e in stats.topArtists.take(5))
                              e.key: e.value,
                          },
                        ),
                        if (stats.totalPurchasePrice > 0)
                          _single(
                            'Сумма покупок',
                            stats.totalPurchasePrice
                                    .toStringAsFixed(2)
                                    .replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ' ')
                                    .replaceAll('.', ',') +
                                ' ₽',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String title, Map<String, int> data,
      {Map<String, String>? labels, int limit = 0}) {
    final entries = (limit > 0 ? data.entries.take(limit) : data.entries)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    final value =
        entries.map((e) => '${labels?[e.key] ?? e.key} ${e.value}').join(' · ');
    return _single(title, value);
  }

  Widget _single(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$title: ',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: VinylPalette.textSecondary),
            ),
            TextSpan(
              text: value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: VinylPalette.textPrimary,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label, this.muted = false});

  final int value;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: muted ? VinylPalette.textSecondary : VinylPalette.accent,
              ),
        ),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: VinylPalette.textSecondary),
        ),
      ],
    );
  }
}
