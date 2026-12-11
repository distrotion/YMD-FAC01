import 'package:csv/csv.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import 'download_csv.dart';

/// The bar columns every plating CSV starts with. The CSV import finds Item, PartName and QTY
/// by these names, so keep them (a line without Program no. has no PartName: import takes QTY only).
class StageCsvBar {
  const StageCsvBar({
    required this.no,
    required this.item,
    required this.partNo,
    required this.partName,
    required this.qty,
    required this.loadingTime,
    required this.row,
  });
  final String no;
  final String item;
  final String partNo;
  final String partName;
  final String qty;
  final String loadingTime;

  /// The MES row, for the tank values.
  final Map<String, dynamic> row;
}

/// Saves the day's bars as CSV with the same tank columns as the table: only the values each
/// tank records. Returns false when MES did not give the tank list.
Future<bool> downloadStageCsv(MesLineSpec spec, String fileName, List<StageCsvBar> bars) async {
  final columns = await MesRepository.fetchStageColumns(spec);
  if (columns == null) return false;

  final header = <String>[
    'NO',
    'Item',
    'PartNO',
    if (spec.hasPlcPart) ...['Part No', 'Part Name'],
    if (spec.showProgramNo) 'PartName',
    'QTY',
    'LoadingTime01'
  ];
  for (final column in columns) {
    for (final value in column.values) {
      header.add('${column.title} ${value.label}');
    }
  }
  final rows = <List<String>>[header];
  for (final bar in bars) {
    rows.add([
      bar.no,
      bar.item,
      bar.partNo,
      if (spec.hasPlcPart) ...[
        MesRepository.plcPartNo(bar.row) ?? '',
        MesRepository.plcPartName(bar.row) ?? '',
      ],
      if (spec.showProgramNo) bar.partName,
      bar.qty,
      bar.loadingTime,
      for (final column in columns)
        for (final value in column.values) MesRepository.stageText(bar.row, column.station, value),
    ]);
  }
  downloadCsv(fileName, const ListToCsvConverter().convert(rows));
  return true;
}
