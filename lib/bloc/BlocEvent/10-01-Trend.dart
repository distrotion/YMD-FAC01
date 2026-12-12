import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../model/trend.dart';
import '../../page/10TREND/Trendvar.dart';

//-------------------------------------------------

abstract class Trend_Event {}

/// Reads the list of recorded channels, then the values of the selected kind.
class Trend_Load extends Trend_Event {}

/// Reads the channel list and the values again with the same kind and range. The list is read
/// too because a channel can be pointed at another tag in MES while this page stays open; its
/// rows then carry the new tag and would not match the old one.
class Trend_Refresh extends Trend_Event {}

class Trend_SelectKind extends Trend_Event {
  Trend_SelectKind(this.kind);
  final String kind;
}

class Trend_SelectRange extends Trend_Event {
  Trend_SelectRange(this.hours);
  final int hours;
}

class TrendState {
  const TrendState({
    this.logs = const [],
    this.selectedKind,
    this.rangeHours = 8,
    this.dataByLog = const {},
    this.loaded = false,
    this.online = true,
    this.loading = false,
  });

  final List<TrendLog> logs;
  final String? selectedKind;
  final int rangeHours;

  /// Values now on screen per channel; they stay while MES does not answer.
  final Map<String, TrendData> dataByLog;
  final bool loaded;
  final bool online;
  final bool loading;

  /// Kinds in the order the line has them (TEMP, AMP, VOLT, ...).
  List<String> get kinds {
    final seen = <String>[];
    for (final log in logs) {
      if (!seen.contains(log.kind)) seen.add(log.kind);
    }
    int rank(String kind) {
      final index = TrendVAR.kindOrder.indexOf(kind);
      return index < 0 ? TrendVAR.kindOrder.length : index;
    }
    seen.sort((a, b) => rank(a).compareTo(rank(b)));
    return seen;
  }

  List<TrendLog> get shownLogs => logs.where((log) => log.kind == selectedKind).toList();

  TrendState copyWith({
    List<TrendLog>? logs,
    String? selectedKind,
    int? rangeHours,
    Map<String, TrendData>? dataByLog,
    bool? loaded,
    bool? online,
    bool? loading,
  }) {
    return TrendState(
      logs: logs ?? this.logs,
      selectedKind: selectedKind ?? this.selectedKind,
      rangeHours: rangeHours ?? this.rangeHours,
      dataByLog: dataByLog ?? this.dataByLog,
      loaded: loaded ?? this.loaded,
      online: online ?? this.online,
      loading: loading ?? this.loading,
    );
  }
}

class Trend_Bloc extends Bloc<Trend_Event, TrendState> {
  Trend_Bloc(this.spec) : super(const TrendState()) {
    on<Trend_Load>((event, emit) => _loadLogs(emit));
    on<Trend_Refresh>((event, emit) => _loadLogs(emit));
    on<Trend_SelectKind>((event, emit) {
      emit(state.copyWith(selectedKind: event.kind, dataByLog: const {}));
      return _loadValues(emit);
    });
    on<Trend_SelectRange>((event, emit) {
      emit(state.copyWith(rangeHours: event.hours, dataByLog: const {}));
      return _loadValues(emit);
    });
  }

  final MesLineSpec spec;

  /// Requests sent to MES at the same time. MES reads its sqlite file one query at a time,
  /// so a small number keeps it answering other pages while a long range is read.
  static const int _parallelRequests = 4;

  /// Counts reads so a slow old reply cannot overwrite a newer one.
  int _requestNumber = 0;

  Future<void> _loadLogs(Emitter<TrendState> emit) async {
    final logs = await MesRepository.fetchTrendLogs(spec);
    if (logs == null) {
      emit(state.copyWith(loaded: true, online: false));
      return;
    }
    emit(state.copyWith(logs: logs, loaded: true, online: true));
    final kinds = state.kinds;
    if (!kinds.contains(state.selectedKind) && kinds.isNotEmpty) {
      emit(state.copyWith(selectedKind: kinds.first));
    }
    await _loadValues(emit);
  }

  Future<void> _loadValues(Emitter<TrendState> emit) async {
    final logs = state.shownLogs;
    if (logs.isEmpty) return;
    final requestNumber = ++_requestNumber;
    emit(state.copyWith(loading: true));
    final toMs = DateTime.now().millisecondsSinceEpoch;
    final fromMs = toMs - state.rangeHours * 3600 * 1000;

    final dataByLog = Map<String, TrendData>.of(state.dataByLog);
    bool anyFailed = false;
    for (int start = 0; start < logs.length; start += _parallelRequests) {
      final batch = logs.skip(start).take(_parallelRequests).toList();
      final results =
          await Future.wait(batch.map((log) => MesRepository.fetchTrend(spec, log.id, fromMs, toMs)));
      if (requestNumber != _requestNumber) return;
      for (int index = 0; index < batch.length; index++) {
        final data = results[index];
        if (data == null) {
          anyFailed = true;
        } else {
          dataByLog[batch[index].id] = data;
        }
      }
      // Charts appear batch by batch instead of all at the end of a long read.
      emit(state.copyWith(dataByLog: Map.of(dataByLog)));
    }
    emit(state.copyWith(dataByLog: dataByLog, online: !anyFailed, loading: false));
  }
}
