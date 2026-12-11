/// One value a tank records, such as Volt or Time.
class StageValue {
  const StageValue({required this.key, required this.label, required this.decimals});

  /// Param key in MES (`volt`, `amp`, `temp`, `rpm`, `time`).
  final String key;

  /// Short column title.
  final String label;
  final int decimals;
}

/// One tank of a line and the values MES records for it. Built from the line's
/// Line Recorder config, so a tank only gets the columns it really has.
class StageColumn {
  const StageColumn({required this.station, required this.title, required this.values});

  /// Station number as MES stores it ("2", "29").
  final String station;

  /// Header text, e.g. "29 Bright Nickel 1".
  final String title;
  final List<StageValue> values;
}
