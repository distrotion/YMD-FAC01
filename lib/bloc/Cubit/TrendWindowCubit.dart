import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/app_config.dart';
import '../../data/mes_repository.dart';
import '../../model/trend.dart';

/// The time window shown in the chart popup of one channel, and its values.
class TrendWindowState {
  const TrendWindowState({
    required this.fromMs,
    required this.toMs,
    this.data,
    this.loading = false,
    this.online = true,
  });

  final int fromMs;
  final int toMs;
  final TrendData? data;
  final bool loading;
  final bool online;

  int get spanMs => toMs - fromMs;

  TrendWindowState copyWith({int? fromMs, int? toMs, TrendData? data, bool? loading, bool? online}) {
    return TrendWindowState(
      fromMs: fromMs ?? this.fromMs,
      toMs: toMs ?? this.toMs,
      data: data ?? this.data,
      loading: loading ?? this.loading,
      online: online ?? this.online,
    );
  }
}

class TrendWindowCubit extends Cubit<TrendWindowState> {
  TrendWindowCubit({required this.spec, required this.logId, required int fromMs, required int toMs})
      : super(TrendWindowState(fromMs: fromMs, toMs: toMs)) {
    _load();
  }

  final MesLineSpec spec;
  final String logId;

  /// Counts reads so a slow old reply cannot overwrite a newer window.
  int _requestNumber = 0;

  /// Moves the window by a share of its width: -0.5 = half a window earlier.
  void shift(double share) {
    final offset = (state.spanMs * share).round();
    _show(state.fromMs + offset, state.toMs + offset);
  }

  /// Keeps the end of the window and changes its width.
  void setSpan(Duration span) => _show(state.toMs - span.inMilliseconds, state.toMs);

  /// The window that ends now, with the same width.
  void toNow() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _show(now - state.spanMs, now);
  }

  /// A whole calendar day, midnight to midnight.
  void showDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    _show(start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
  }

  void reload() => _load();

  void _show(int fromMs, int toMs) {
    emit(TrendWindowState(fromMs: fromMs, toMs: toMs, data: state.data, online: state.online));
    _load();
  }

  Future<void> _load() async {
    final requestNumber = ++_requestNumber;
    emit(state.copyWith(loading: true));
    final data = await MesRepository.fetchTrend(spec, logId, state.fromMs, state.toMs);
    if (isClosed || requestNumber != _requestNumber) return;
    if (data == null) {
      emit(state.copyWith(loading: false, online: false));
    } else {
      emit(TrendWindowState(fromMs: state.fromMs, toMs: state.toMs, data: data, online: true));
    }
  }
}
