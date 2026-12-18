import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../collection/models/copy.dart';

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
