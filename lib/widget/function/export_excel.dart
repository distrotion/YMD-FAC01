import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../model/day_report.dart';

/// Builds the day report as an Excel file with one sheet per kind of value.
///
/// Sheet "All" has every value side by side; the other sheets (Time, Temp, Volt, ...) hold one
/// kind each, so a column can be charted or averaged without picking cells apart.
/// Returns the bytes of the .xlsx file, or null when the file could not be built.
/// Kept free of browser code so it can be tested without a browser.
List<int>? buildDayReportExcel(DayReport report) {
  final workbook = Excel.createExcel();
  const allSheet = 'All';
  workbook.rename(workbook.getDefaultSheet() ?? 'Sheet1', allSheet);

  // Only stage/value pairs that have data this day become columns.
  final usedKeysByStage = <int, Set<String>>{};
  for (final job in report.jobs) {
    job.valuesByStage.forEach((stage, values) {
      usedKeysByStage.putIfAbsent(stage, () => <String>{}).addAll(values.keys);
    });
  }
  final fields = report.fields.where((field) {
    return usedKeysByStage.values.any((keys) => keys.contains(field.key));
  }).toList();

  final allColumns = <_Column>[
    for (final stage in report.stages)
      for (final field in fields)
        if (usedKeysByStage[stage.position]?.contains(field.key) ?? false)
          _Column(stage, field.key, '${_stageTitle(stage)} ${_fieldTitle(field.label, field.unit)}'),
  ];
  _writeSheet(workbook[allSheet], report, allColumns);

  for (final field in fields) {
    final columns = <_Column>[
      for (final stage in report.stages)
        if (usedKeysByStage[stage.position]?.contains(field.key) ?? false)
          _Column(stage, field.key, _stageTitle(stage)),
    ];
    if (columns.isEmpty) continue;
    _writeSheet(workbook[_fieldTitle(field.label, field.unit)], report, columns);
  }

  workbook.setDefaultSheet(allSheet);
  return workbook.encode();
}

class _Column {
  const _Column(this.stage, this.key, this.title);
  final ReportStage stage;
  final String key;
  final String title;
}

String _stageTitle(ReportStage stage) =>
    '${stage.position.toString().padLeft(2, '0')} ${stage.name}';

/// Sheet names may not contain  / \ ? * [ ] :  and are limited to 31 characters.
String _fieldTitle(String label, String unit) {
  final text = unit.isEmpty ? label : '$label ($unit)';
  final clean = text.replaceAll(RegExp(r'[/\\?*\[\]:]'), ' ').trim();
  return clean.length > 31 ? clean.substring(0, 31) : clean;
}

void _writeSheet(Sheet sheet, DayReport report, List<_Column> columns) {
  final headerStyle = CellStyle(bold: true);
  final headers = [
    'Item',
    'Jig',
    if (report.hasPlcPart) ...['Part No', 'Part Name'],
    'Part number',
    if (report.showProgramNo) 'Part name',
    'QTY',
    'Loading time'
  ]
      .followedBy(columns.map((column) => column.title))
      .toList();
  sheet.appendRow([for (final header in headers) TextCellValue(header)]);
  for (int column = 0; column < headers.length; column++) {
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0)).cellStyle =
        headerStyle;
  }

  final timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
  for (final job in report.jobs) {
    sheet.appendRow([
      TextCellValue(job.itemId),
      TextCellValue(job.jig),
      if (report.hasPlcPart) ...[TextCellValue(job.plcPartNo), TextCellValue(job.plcPartName)],
      TextCellValue(job.partNumber),
      if (report.showProgramNo) TextCellValue(job.partName),
      TextCellValue(job.qty),
      TextCellValue(job.loadedAt == null ? '' : timeFormat.format(job.loadedAt!)),
      for (final column in columns) _numberCell(job.valuesByStage[column.stage.position]?[column.key]),
    ]);
  }
}

/// Empty cell for a missing value: a 0 would read as a real measurement.
CellValue? _numberCell(num? value) {
  if (value == null) return null;
  if (value is int || value == value.roundToDouble()) return IntCellValue(value.round());
  return DoubleCellValue(value.toDouble());
}
