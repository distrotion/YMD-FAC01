import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../data/odd_bar.dart';
import '../../model/line_row.dart';
import '../../widget/function/export_stage_csv.dart';

/// Bars of one line for the dashboard (today, live) and the report (one day, CSV export).
abstract class LineRowsEvent {}

/// Today's newest bars. Sent every few seconds; an unchanged reply does not rebuild the page.
class LineRowsLive extends LineRowsEvent {}

/// Every bar of [date] (`YYYY-MM-DD`).
class LineRowsDay extends LineRowsEvent {
  LineRowsDay(this.date);
  final String date;
}

/// Every bar of [date], then downloads them as CSV.
class LineRowsExportCsv extends LineRowsEvent {
  LineRowsExportCsv(this.date);
  final String date;
}

class LineRowsState {
  const LineRowsState({this.rows = const [], this.error = '', this.errorNumber = 0});
  final List<LineRow> rows;

  /// Last failure to tell the user about; [errorNumber] goes up with each one.
  final String error;
  final int errorNumber;

  LineRowsState withRows(List<LineRow> rows) =>
      LineRowsState(rows: rows, error: error, errorNumber: errorNumber);
  LineRowsState withError(String message) =>
      LineRowsState(rows: rows, error: message, errorNumber: errorNumber + 1);
}

class LineRowsBloc extends Bloc<LineRowsEvent, LineRowsState> {
  LineRowsBloc(this.spec) : super(const LineRowsState()) {
    on<LineRowsLive>(_onLive);
    on<LineRowsDay>(_onDay);
    on<LineRowsExportCsv>(_onExportCsv);
  }

  final MesLineSpec spec;

  /// The dashboard shows only the newest bars.
  static const int liveRowLimit = 50;

  bool _liveLoading = false;
  String _liveSignature = '';

  Future<void> _onLive(LineRowsLive event, Emitter<LineRowsState> emit) async {
    // A slow MES must not pile up timer ticks.
    if (_liveLoading) return;
    _liveLoading = true;
    try {
      final response = await MesRepository.fetchWideRows(spec);
      if (response.statusCode != 200 || response.signature == _liveSignature) return;
      _liveSignature = response.signature;
      emit(state.withRows(_toRows(response.data.take(liveRowLimit).toList())));
    } finally {
      _liveLoading = false;
    }
  }

  Future<void> _onDay(LineRowsDay event, Emitter<LineRowsState> emit) async {
    final rows = await _loadDay(event.date);
    emit(rows == null ? state.withError('Cannot load data from MES') : state.withRows(rows));
  }

  Future<void> _onExportCsv(LineRowsExportCsv event, Emitter<LineRowsState> emit) async {
    final rows = await _loadDay(event.date);
    if (rows == null) {
      emit(state.withError('Cannot load data from MES'));
      return;
    }
    emit(state.withRows(rows));
    final saved = await downloadStageCsv(spec, 'DATA ${spec.label} ${event.date}.csv', [
      for (final row in rows)
        StageCsvBar(
          no: row.no,
          item: row.itemId,
          partNo: row.barNo,
          partName: row.programNo,
          qty: row.qty,
          loadingTime: row.loadingTime,
          row: row.raw,
        ),
    ]);
    if (!saved) emit(state.withError('Cannot read the tank list from MES'));
  }

  /// Null when MES did not answer.
  Future<List<LineRow>?> _loadDay(String date) async {
    final response = await MesRepository.fetchWideRows(spec, date: date);
    if (response.statusCode != 200) return null;
    return _toRows(response.data);
  }

  /// Table rows, with the odd-time check of the line done over the same rows.
  List<LineRow> _toRows(List<Map<String, dynamic>> wideRows) {
    final rule = spec.oddBarRule;
    final oddReasons = rule == null
        ? const <int, String>{}
        : findOddBars<Map<String, dynamic>>(
            wideRows,
            rule,
            timeOf: MesRepository.stageTime,
            finishedOf: (row) => row['Finished'] == true,
            skipOf: (row) => row['Incomplete'] == true,
            stationName: (station) => 'tank ${station.padLeft(2, '0')}',
          );
    return [
      for (var i = 0; i < wideRows.length; i++)
        LineRow.fromWide(i, wideRows[i], oddReason: oddReasons[i]),
    ];
  }
}
