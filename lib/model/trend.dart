class TrendSeries {
  const TrendSeries({required this.tag, required this.label});
  final String tag;
  final String label;
}

/// One recorded group of values in MES (a datalog), for example all temperatures of a line.
/// One recorded channel in MES (a datalog), for example the temperature of one tank.
/// MES keeps one datalog per channel, grouped by kind as `<LINE>-TEMP`, `<LINE>-AMP`, ...
class TrendLog {
  const TrendLog(
      {required this.id, required this.name, required this.kind, required this.series});
  final String id;
  final String name;

  /// End of the MES group name: TEMP, AMP, VOLT, RPM.
  final String kind;
  final List<TrendSeries> series;

  String get title => series.isEmpty ? name : series.first.label;
}

class TrendPoint {
  const TrendPoint(this.ms, this.value);
  final int ms;
  final double value;
}

class TrendData {
  const TrendData({required this.fromMs, required this.toMs, required this.pointsByTag});
  final int fromMs;
  final int toMs;
  final Map<String, List<TrendPoint>> pointsByTag;

  bool get isEmpty => pointsByTag.values.every((points) => points.isEmpty);
}
