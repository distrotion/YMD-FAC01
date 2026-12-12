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
  const LineRowsState({
    this.rows = const [],
    this.date = '',
    this.loaded = false,
    this.failed = false,
    this.lastReadAt,
    this.error = '',
    this.errorNumber = 0,
  });
  final List<LineRow> rows;

  /// Day of [rows] (`YYYY-MM-DD`); empty for the live dashboard.
  final String date;

  /// MES has answered at least once; until then the page is still reading.
  final bool loaded;

  /// The latest read got no answer from MES; [rows] (if any) are from [lastReadAt].
  final bool failed;
  final DateTime? lastReadAt;

  /// Last failure to tell the user about; [errorNumber] goes up with each one.
  final String error;
  final int errorNumber;

  LineRowsState withRows(List<LineRow> rows, {String date = ''}) => LineRowsState(
      rows: rows,
      date: date,
      loaded: true,
      lastReadAt: DateTime.now(),
      error: error,
      errorNumber: errorNumber);

  /// Same rows, but MES is answering again.
  LineRowsState answered() => LineRowsState(
      rows: rows,
      date: date,
      loaded: true,
      lastReadAt: DateTime.now(),
      error: error,
      errorNumber: errorNumber);

  /// MES did not answer. [keepRows] false drops rows that belong to another day.
  /// [notify] also raises a notification (a press of a button), not on the silent live refresh.
  /// [answeredAt] is the last time MES answered, when that is later than the rows' own time.
  LineRowsState noAnswer(String message,
          {bool keepRows = true, bool notify = true, DateTime? answeredAt}) =>
      LineRowsState(
          rows: keepRows ? rows : const [],
          date: keepRows ? date : '',
          loaded: loaded,
          failed: true,
          lastReadAt: keepRows ? (answeredAt ?? lastReadAt) : null,
          error: notify ? message : error,
          errorNumber: notify ? errorNumber + 1 : errorNumber);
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

  /// Last time the live refresh got an answer (unchanged data is not emitted, so not in state).
  DateTime? _liveAnsweredAt;

  Future<void> _onLive(LineRowsLive event, Emitter<LineRowsState> emit) async {
    // A slow MES must not pile up timer ticks.
    if (_liveLoading) return;
    _liveLoading = true;
    try {
      final response = await MesRepository.fetchWideRows(spec);
      if (response.statusCode != 200) {
        if (!state.failed) {
          emit(state.noAnswer('No reply from MES', notify: false, answeredAt: _liveAnsweredAt));
        }
        return;
      }
      _liveAnsweredAt = DateTime.now();
      if (response.signature == _liveSignature) {
        if (state.failed) emit(state.answered());
        return;
      }
      _liveSignature = response.signature;
      emit(state.withRows(_toRows(response.data.take(liveRowLimit).toList())));
    } finally {
      _liveLoading = false;
    }
  }

  Future<void> _onDay(LineRowsDay event, Emitter<LineRowsState> emit) async {
    final rows = await _loadDay(event.date);
    emit(rows == null
        // rows of another day must not stay on screen under the new date
        ? state.noAnswer('Cannot load data from MES', keepRows: state.date == event.date)
        : state.withRows(rows, date: event.date));
  }

  Future<void> _onExportCsv(LineRowsExportCsv event, Emitter<LineRowsState> emit) async {
    final rows = await _loadDay(event.date);
    if (rows == null) {
      emit(state.noAnswer('Cannot load data from MES', keepRows: state.date == event.date));
      return;
    }
    emit(state.withRows(rows, date: event.date));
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
    if (!saved) emit(state.noAnswer('Cannot read the tank list from MES'));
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
