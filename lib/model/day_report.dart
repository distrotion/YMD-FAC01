import 'line_monitor.dart';

class ReportStage {
  const ReportStage(this.position, this.name);
  final int position;
  final String name;
}

/// One jig of the day with the real values of every stage it passed.
class ReportJob {
  const ReportJob({
    required this.itemId,
    required this.jig,
    required this.partNumber,
    required this.partName,
    required this.qty,
    required this.loadedAt,
    required this.valuesByStage,
    this.plcPartNo = '',
    this.plcPartName = '',
  });

  final String itemId;
  final String jig;
  final String partNumber;
  final String partName;
  final String qty;
  final DateTime? loadedAt;

  /// Part No / Part Name the MES script read from the PLC for this bar ('' = not looked up).
  final String plcPartNo;
  final String plcPartName;

  /// stage position -> value key (time, temp, volt, amp, rpm) -> value in real units.
  final Map<int, Map<String, num>> valuesByStage;
}

class DayReport {
  const DayReport(
      {required this.dateKey,
      required this.stages,
      required this.fields,
      required this.jobs,
      this.hasPlcPart = false,
      this.showProgramNo = true});
  final String dateKey;

  /// True for lines whose bars get a PLC Part No / Part Name (the export adds two columns).
  final bool hasPlcPart;

  /// False drops the hand-typed Program no. ('Part name') column from the export.
  final bool showProgramNo;
  final List<ReportStage> stages;
  final List<MonitorField> fields;
  final List<ReportJob> jobs;
}
