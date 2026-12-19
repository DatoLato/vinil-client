import '../models/copy.dart';

/// Агрегаты по списку копий. Всё считается client-side из уже загруженного
/// списка — CRM не участвует, поэтому статистика честно отражает текущий
/// фильтр на главном экране.
class CollectionStats {
  CollectionStats({
    required this.copiesCount,
    required this.uniqueReleases,
    required this.digitizedCount,
    required this.byStatus,
    required this.byShelf,
    required this.byFormat,
    required this.byCountry,
    required this.byColor,
    required this.topArtists,
    required this.totalPurchasePrice,
  });

  final int copiesCount;

  /// Уникальных релизов (по discogs_id). Разница copiesCount - uniqueReleases
  /// — это дубликаты: несколько экземпляров одного релиза.
  final int uniqueReleases;
  final int digitizedCount;

  final Map<String, int> byStatus;
  final Map<String, int> byShelf;
  final Map<String, int> byFormat;
  final Map<String, int> byCountry;
  final Map<String, int> byColor;

  /// Топ-5 артистов: (оригинальное написание, количество копий).
  final List<MapEntry<String, int>> topArtists;
  final double totalPurchasePrice;

  int get duplicates => copiesCount - uniqueReleases;

  factory CollectionStats.compute(List<VinylCopy> copies) {
    int uniqueReleases = 0;
    final byStatus = <String, int>{};
    final byShelf = <String, int>{};
    final byFormat = <String, int>{};
    final byCountry = <String, int>{};
    final byColor = <String, int>{};
    final byArtist = <String, MapEntry<String, int>>{};
    var digitizedCount = 0;
    var totalPurchasePrice = 0.0;

    final seenReleases = <String>{};
    for (final copy in copies) {
      // Релизы без кэша не считаем уникальными — они всё равно попадают
      // в общий счётчик экземпляров.
      if (copy.release != null) seenReleases.add(copy.release!.discogsId);

      byStatus.update(copy.status, (v) => v + 1, ifAbsent: () => 1);
      if (copy.digitized) digitizedCount++;
      final shelf = copy.shelf ?? '';
      if (shelf.isNotEmpty) byShelf.update(shelf, (v) => v + 1, ifAbsent: () => 1);

      final release = copy.release;
      if (release != null) {
        _bump(byFormat, release.format);
        _bump(byCountry, release.country);
        _bump(byColor, release.color);
      }

      final artist = copy.artist;
      if (artist.isNotEmpty) {
        final key = artist.toLowerCase();
        final existing = byArtist[key];
        byArtist[key] = existing == null
            ? MapEntry(artist, 1)
            : MapEntry(existing.key, existing.value + 1);
      }

      final price = double.tryParse(
              (copy.purchasePrice ?? '').replaceAll(',', '.')) ??
          0;
      totalPurchasePrice += price;
    }
    uniqueReleases = seenReleases.length;

    final topArtists = byArtist.values.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return CollectionStats(
      copiesCount: copies.length,
      uniqueReleases: uniqueReleases,
      digitizedCount: digitizedCount,
      byStatus: byStatus,
      byShelf: byShelf,
      byFormat: _sorted(byFormat),
      byCountry: _sorted(byCountry),
      byColor: _sorted(byColor),
      topArtists: topArtists,
      totalPurchasePrice: totalPurchasePrice,
    );
  }

  static void _bump(Map<String, int> map, String? value) {
    final v = value ?? '';
    if (v.isEmpty) return;
    map.update(v, (n) => n + 1, ifAbsent: () => 1);
  }

  /// Самые частые значения первыми — для «топ-3» в UI.
  static Map<String, int> _sorted(Map<String, int> map) {
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(entries);
  }
}
