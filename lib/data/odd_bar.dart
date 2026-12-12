/// Spots bars whose tank times do not look like a real load ("probably an empty bar").
///
/// PEELING02 records every PLC cycle, loaded or not, and no PLC value tells them apart, so the
/// only hint is the times. Display only: a flagged bar is still shown and nothing is written.
class OddBarRule {
  const OddBarRule({
    required this.stations,
    this.oneOfStations = const [],
    this.oneOfName = '',
    this.relativeLimit = 0.5,
    this.minLimitSeconds = 30,
  });

  /// Stations whose time is compared with the usual time of that station.
  final List<String> stations;

  /// A finished bar goes through one of these (in turn) and is odd when it has a time in none.
  /// Their times are also compared, each with its own usual time.
  final List<String> oneOfStations;

  /// Name of the [oneOfStations] group in the reason text.
  final String oneOfName;

  /// A time is odd when it is further from the usual time than this share of it...
  final double relativeLimit;

  /// ...or than this many seconds, whichever is larger (short rinses vary by a few seconds).
  final double minLimitSeconds;
}

/// Reason per row index for the rows that look odd; rows not in the map look normal.
///
/// [timeOf] gives a row's recorded time in one station (null when it has none); [finishedOf]
/// tells a bar that left the line from one still running; [skipOf] rows (a record the recorder
/// lost part of) still count towards the usual times but are never flagged. The usual time of each station is the
/// median of the rows given, so it follows the line's own rhythm instead of fixed numbers.
Map<int, String> findOddBars<T>(
  List<T> rows,
  OddBarRule rule, {
  required num? Function(T row, String station) timeOf,
  required bool Function(T row) finishedOf,
  bool Function(T row)? skipOf,
  String Function(String station)? stationName,
}) {
  final name = stationName ?? (station) => 'tank $station';
  final checked = [...rule.stations, ...rule.oneOfStations];
  final usual = <String, double>{};
  for (final station in checked) {
    final times = [
      for (final row in rows)
        if (_positive(timeOf(row, station)) case final time?) time,
    ];
    if (times.isNotEmpty) usual[station] = _median(times);
  }

  final reasons = <int, String>{};
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    if (skipOf?.call(row) ?? false) continue;
    final found = <String>[];
    for (final station in checked) {
      final time = _positive(timeOf(row, station));
      final typical = usual[station];
      if (time == null || typical == null) continue;
      final limit = _max(typical * rule.relativeLimit, rule.minLimitSeconds);
      if ((time - typical).abs() > limit) {
        found.add('${name(station)} ${time.round()} s (usual ${typical.round()} s)');
      }
    }
    final skippedGroup = rule.oneOfStations.isNotEmpty &&
        finishedOf(row) &&
        rule.oneOfStations.every((station) => _positive(timeOf(row, station)) == null);
    if (skippedGroup) found.add('no time in any ${rule.oneOfName}');
    if (found.isNotEmpty) reasons[index] = found.join('\n');
  }
  return reasons;
}

/// Zero means "no time" in MES (an idle timer), like the tables show it.
double? _positive(num? value) =>
    value == null || value.isNaN || value <= 0 ? null : value.toDouble();

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

double _max(double a, double b) => a > b ? a : b;
