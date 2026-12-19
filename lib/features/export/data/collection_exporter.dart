import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../collection/models/copy.dart';
import '../../collection/stats/collection_stats.dart';

/// Генерирует XLSX из списка копий. Колонки повторяют данные CRM +
/// кэшированный релиз. Возвращает готовый файл во временном каталоге.
class CollectionExporter {
  Future<File> exportXlsx(List<VinylCopy> copies) async {
    final excel = Excel.createExcel();
    final sheet = excel.sheets.values.first;

    sheet.appendRow(_header.map((h) => TextCellValue(h)).toList());

    final dateFormat = DateFormat('yyyy-MM-dd');
    for (final copy in copies) {
      sheet.appendRow([
        TextCellValue(copy.barcode),
        TextCellValue(copy.artist),
        TextCellValue(copy.title),
        TextCellValue(copy.release?.year ?? ''),
        TextCellValue(copy.release?.country ?? ''),
        TextCellValue(copy.release?.format ?? ''),
        TextCellValue(copy.release?.color ?? ''),
        TextCellValue(copy.release?.label ?? ''),
        TextCellValue(copy.release?.catalogNumber ?? ''),
        TextCellValue(copy.status),
        TextCellValue(copy.conditionMedia ?? ''),
        TextCellValue(copy.conditionSleeve ?? ''),
        TextCellValue(copy.digitized ? 'yes' : 'no'),
        TextCellValue(copy.shelf ?? ''),
        TextCellValue(copy.purchaseDate ?? ''),
        TextCellValue(copy.purchasePrice ?? ''),
        TextCellValue(copy.notes ?? ''),
        TextCellValue(
            copy.createdAt == null ? '' : dateFormat.format(copy.createdAt!)),
      ]);
    }

    // Сводка отдельным листом: итоги по коллекции целиком, а не по фильтру.
    _appendSummarySheet(excel, copies);

    final bytes = await excel.save();
    if (bytes == null) {
      throw Exception('Не удалось сформировать XLSX');
    }

    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/vinyl_collection_$stamp.xlsx');
    await file.writeAsBytes(bytes);
    return file;
  }

  void _appendSummarySheet(Excel excel, List<VinylCopy> copies) {
    final summary = excel['Сводка'];
    final stats = CollectionStats.compute(copies);
    final rub = stats.totalPurchasePrice
            .toStringAsFixed(2)
            .replaceAll('.', ',') +
        ' ₽';

    void row(String label, String value) =>
        summary.appendRow([TextCellValue(label), TextCellValue(value)]);

    row('Экземпляров', '${stats.copiesCount}');
    row('Уникальных релизов', '${stats.uniqueReleases}');
    row('Дубликатов (лишних экземпляров)', '${stats.duplicates}');
    row('Оцифровано',
        '${stats.digitizedCount} из ${stats.copiesCount}');
    if (stats.totalPurchasePrice > 0) row('Сумма покупок', rub);
    summary.appendRow([TextCellValue('')]);

    row('Статусы', _counts(stats.byStatus));
    row('Полки', _counts(stats.byShelf));
    row('Форматы', _counts(stats.byFormat));
    row('Страны', _counts(stats.byCountry));
    row('Цвета', _counts(stats.byColor));
    summary.appendRow([TextCellValue('')]);
    row(
      'Топ артистов',
      stats.topArtists
          .take(5)
          .map((e) => '${e.key} — ${e.value}')
          .join(', '),
    );
  }

  String _counts(Map<String, int> data) =>
      data.entries.map((e) => '${e.key}: ${e.value}').join(', ');

  static const List<String> _header = [
    'Barcode',
    'Artist',
    'Title',
    'Year',
    'Country',
    'Format',
    'Color',
    'Label',
    'Catalog No.',
    'Status',
    'Condition Media',
    'Condition Sleeve',
    'Digitized',
    'Shelf',
    'Purchase Date',
    'Purchase Price',
    'Notes',
    'Added',
  ];
}
