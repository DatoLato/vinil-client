import 'copy.dart';

/// Группа копий одного релиза. Ключ — discogs_id релиза; копии без кэша
/// релиза группируются каждая сама по себе (свернуть нечего, но нумерация
/// и поиск всё равно работают). Порядок групп — первое вхождение в
/// исходном списке (сервер отдаёт по дате добавления, новые сверху).
class ReleaseGroup {
  ReleaseGroup({required this.copies});

  final List<VinylCopy> copies;

  /// Представитель группы: обложка, артист и прочее берём у первой.
  VinylCopy get primary => copies.first;

  String get key => primary.release == null
      ? 'n${primary.id}'
      : 'r${primary.release!.discogsId}';
}

List<ReleaseGroup> groupCopies(List<VinylCopy> copies) {
  final byKey = <String, ReleaseGroup>{};
  final order = <String>[];
  for (final c in copies) {
    final key = c.release == null
        ? 'n${c.id}'
        : 'r${c.release!.discogsId}';
    final existing = byKey[key];
    if (existing == null) {
      byKey[key] = ReleaseGroup(copies: [c]);
      order.add(key);
    } else {
      existing.copies.add(c);
    }
  }
  return [for (final k in order) byKey[k]!];
}
