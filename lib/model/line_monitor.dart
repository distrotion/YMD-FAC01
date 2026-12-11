/// One value the line records per stage (time, amp, volt, ...), as configured in MES.
class MonitorField {
  const MonitorField(
      {required this.key, required this.label, required this.unit, required this.decimals});
  final String key;
  final String label;
  final String unit;
  final int decimals;
}

/// One stage of the line and the jig that is in it right now, if any.
class MonitorStage {
  const MonitorStage({
    required this.position,
    required this.name,
    this.jig,
    this.arriveMs,
    this.params = const {},
  });

  final int position;
  final String name;

  /// Jig number in this stage; null when the stage is empty.
  final String? jig;

  /// When the jig arrived, in server epoch milliseconds.
  final int? arriveMs;
  final Map<String, num> params;

  bool get occupied => jig != null;
}

/// The whole line at one moment.
class LineMonitorSnapshot {
  const LineMonitorSnapshot(
      {required this.stages,
      required this.fields,
      required this.fetchedAt,
      this.robots = const []});
  final List<MonitorStage> stages;
  final List<MonitorField> fields;

  /// Stage number each lifting robot is at, robot 1 first; null when it was not read.
  final List<int?> robots;

  /// Browser time when this snapshot was read; timers count on from here.
  final DateTime fetchedAt;

  int get jigCount => stages.where((stage) => stage.occupied).length;
}
