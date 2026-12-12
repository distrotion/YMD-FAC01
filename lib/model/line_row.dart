import 'package:intl/intl.dart';

/// One bar (jig) as the dashboard and report tables show it.
class LineRow {
  const LineRow({
    required this.no,
    required this.itemId,
    required this.barNo,
    required this.programNo,
    required this.qty,
    required this.loadingTime,
    required this.raw,
    this.oddReason,
  });

  /// MES lost part of this bar's run, so missing stages say nothing about the bar.
  bool get incomplete => raw['Incomplete'] == true;

  /// Row number on screen, from 1.
  final String no;

  /// `<yyyymmdd>-<jig>`: the key MES saves hand-typed values under.
  final String itemId;
  final String barNo;

  /// Hand-typed Program no. (MES header `PartName`).
  final String programNo;
  final String qty;

  /// `dd/MM/yyyy hh:mm a`, or "-".
  final String loadingTime;

  /// The whole wide row; the stage cells and PLC part columns are read from it.
  final Map<String, dynamic> raw;

  /// Why the times look like an empty bar; null when they look normal.
  final String? oddReason;

  /// Builds the row shown at [index] from a wide row of [MesRepository.fetchWideRows].
  factory LineRow.fromWide(int index, Map<String, dynamic> wide, {String? oddReason}) =>
      LineRow(
        no: '${index + 1}',
        itemId: _cell(wide['ItemID']),
        barNo: _cell(wide['PartNumber']),
        programNo: _cell(wide['PartName']),
        qty: _cell(wide['QTY']),
        loadingTime: _loadingTime(wide['LoadingTime']),
        raw: Map<String, dynamic>.from(wide),
        oddReason: oddReason,
      );

  /// Missing values and "0" show as "-", like the old tables.
  static String _cell(Object? value) {
    if (value == null) return '-';
    final text = '$value';
    return text == '0' ? '-' : text;
  }

  static String _loadingTime(Object? epochMs) {
    final ms = int.tryParse('${epochMs ?? ''}');
    if (ms == null) return '-';
    return DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(ms));
  }
}
