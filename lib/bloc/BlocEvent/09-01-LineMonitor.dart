import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../model/line_monitor.dart';

//-------------------------------------------------

abstract class LineMonitor_Event {}

class LineMonitor_Refresh extends LineMonitor_Event {}

class LineMonitorState {
  const LineMonitorState({this.snapshot, this.online = true, this.loaded = false});

  /// Last line state that was read; stays on screen while MES does not answer.
  final LineMonitorSnapshot? snapshot;

  /// False when the latest request failed.
  final bool online;

  /// False until the first request has finished.
  final bool loaded;
}

class LineMonitor_Bloc extends Bloc<LineMonitor_Event, LineMonitorState> {
  LineMonitor_Bloc(this.spec) : super(const LineMonitorState()) {
    on<LineMonitor_Refresh>((event, emit) {
      return _refresh(emit);
    });
  }

  final MesLineSpec spec;
  bool _loading = false;

  Future<void> _refresh(Emitter<LineMonitorState> emit) async {
    // One request at a time: a slow reply must not be overtaken by the next tick.
    if (_loading) return;
    _loading = true;
    try {
      final snapshot = await MesRepository.fetchLineMonitor(spec);
      emit(LineMonitorState(
        snapshot: snapshot ?? state.snapshot,
        online: snapshot != null,
        loaded: true,
      ));
    } finally {
      _loading = false;
    }
  }
}
