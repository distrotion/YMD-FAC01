/// Order of bars (MES Line Recorder jobs) as they went into the line: oldest first.
///
/// Normally the entry time (`enter_at`, shown as Loading time) decides. When recording starts,
/// MES finds every bar already on the line within a few seconds, so their entry times say
/// nothing about which went in first. Bars that arrive less than [_burstGapMs] apart are one
/// such burst, and inside it the bar further down the line (higher first station) is older.
/// Parallel tanks (Dull Sn 1-4 = stations 30-33) hold bars of the same age, so two neighbours
/// at most [_parallelTankSpan] stations apart are put in bar-number order instead.
List<Map<String, dynamic>> sortBarsOldestFirst(Iterable<Map<String, dynamic>> jobs) {
  final byTime = jobs.toList()..sort(_byTimeThenKey);
  final ordered = <Map<String, dynamic>>[];
  var burst = <Map<String, dynamic>>[];
  for (final job in byTime) {
    if (burst.isNotEmpty && _enterMs(job) - _enterMs(burst.last) >= _burstGapMs) {
      ordered.addAll(_orderBurst(burst));
      burst = [];
    }
    burst.add(job);
  }
  ordered.addAll(_orderBurst(burst));
  return ordered;
}

/// Loads on these lines are minutes apart; bars found within a minute of each other were found
/// together, not loaded one after another.
const int _burstGapMs = 60 * 1000;
const int _parallelTankSpan = 3;

List<Map<String, dynamic>> _orderBurst(List<Map<String, dynamic>> burst) {
  if (burst.length < 2) return burst;
  final ordered = List.of(burst)
    ..sort((a, b) {
      final byStation = (_firstStation(b) ?? 0).compareTo(_firstStation(a) ?? 0);
      if (byStation != 0) return byStation;
      final byBar = _barNo(a).compareTo(_barNo(b));
      return byBar != 0 ? byBar : _byTimeThenKey(a, b);
    });
  // Neighbours in parallel tanks: the lower bar number went in first.
  var swapped = true;
  while (swapped) {
    swapped = false;
    for (var i = 0; i + 1 < ordered.length; i++) {
      final ahead = ordered[i];
      final behind = ordered[i + 1];
      final stationGap = (_firstStation(ahead) ?? 0) - (_firstStation(behind) ?? 0);
      if (stationGap <= _parallelTankSpan && _barNo(behind) < _barNo(ahead)) {
        ordered[i] = behind;
        ordered[i + 1] = ahead;
        swapped = true;
      }
    }
  }
  return ordered;
}

int _byTimeThenKey(Map<String, dynamic> a, Map<String, dynamic> b) {
  final byTime = _enterMs(a).compareTo(_enterMs(b));
  return byTime != 0 ? byTime : '${a['job_key']}'.compareTo('${b['job_key']}');
}

int _enterMs(Map<String, dynamic> job) => int.tryParse('${job['enter_at'] ?? ''}') ?? 0;

int _barNo(Map<String, dynamic> job) => int.tryParse('${job['carrier'] ?? ''}') ?? 1 << 30;

int? _firstStation(Map<String, dynamic> job) {
  final steps = job['steps'];
  if (steps is! List || steps.isEmpty || steps.first is! Map) return null;
  return int.tryParse('${(steps.first as Map)['station']}');
}
