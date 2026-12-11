import 'package:datamonitor01/model/day_report.dart';
import 'package:datamonitor01/model/line_monitor.dart';
import 'package:datamonitor01/widget/function/export_excel.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fields = [
    MonitorField(key: 'time', label: 'Time', unit: 's', decimals: 0),
    MonitorField(key: 'amp', label: 'Amp', unit: 'A', decimals: 0),
    MonitorField(key: 'volt', label: 'Volt', unit: 'V', decimals: 1),
    MonitorField(key: 'rpm', label: 'Rpm', unit: 'rpm', decimals: 0),
  ];
  const stages = [ReportStage(1, 'Loading Station'), ReportStage(19, 'Cu Cyanide Plate 1')];

  DayReport reportWith(List<ReportJob> jobs) =>
      DayReport(dateKey: '20261210', stages: stages, fields: fields, jobs: jobs);

  test('one sheet per kind of value that has data, plus All', () {
    final bytes = buildDayReportExcel(reportWith([
      ReportJob(
        itemId: '20261210-99',
        jig: '99',
        partNumber: '',
        partName: 'Bracket #7',
        qty: '120',
        loadedAt: DateTime(2026, 12, 10, 8, 30),
        valuesByStage: {
          1: {'time': 20},
          19: {'time': 638, 'amp': 148, 'volt': 2.9},
        },
      ),
    ]));
    expect(bytes, isNotNull);

    final workbook = Excel.decodeBytes(bytes!);
    // Rpm has no data this day, so it gets no sheet.
    expect(workbook.tables.keys.toSet(), {'All', 'Time (s)', 'Amp (A)', 'Volt (V)'});

    final all = workbook.tables['All']!;
    expect(all.rows.first.map((cell) => cell?.value.toString()).toList(), [
      'Item', 'Jig', 'Part number', 'Part name', 'QTY', 'Loading time',
      '01 Loading Station Time (s)',
      '19 Cu Cyanide Plate 1 Time (s)',
      '19 Cu Cyanide Plate 1 Amp (A)',
      '19 Cu Cyanide Plate 1 Volt (V)',
    ]);
    final row = all.rows[1].map((cell) => cell?.value.toString()).toList();
    expect(row.sublist(0, 6),
        ['20261210-99', '99', '', 'Bracket #7', '120', '2026-12-10 08:30:00']);
    expect(row.sublist(6), ['20', '638', '148', '2.9']);

    final volt = workbook.tables['Volt (V)']!;
    expect(volt.rows.first.last?.value.toString(), '19 Cu Cyanide Plate 1');
    expect(volt.rows[1].last?.value.toString(), '2.9');
  });

  test('a line with the PLC part lookup gets Part No and Part Name after Jig', () {
    final bytes = buildDayReportExcel(DayReport(
      dateKey: '20261211',
      stages: stages,
      fields: fields,
      hasPlcPart: true,
      showProgramNo: false,
      jobs: [
        ReportJob(
          itemId: '20261211-167',
          jig: '167',
          partNumber: '',
          partName: '',
          qty: '',
          loadedAt: DateTime(2026, 12, 11, 0, 0, 22),
          plcPartNo: '146',
          plcPartName: 'DEL TA',
          valuesByStage: {
            1: {'time': 20},
          },
        ),
      ],
    ));
    final all = Excel.decodeBytes(bytes!).tables['All']!;
    expect(all.rows.first.take(4).map((cell) => cell?.value.toString()).toList(),
        ['Item', 'Jig', 'Part No', 'Part Name']);
    expect(all.rows[1].take(4).map((cell) => cell?.value.toString()).toList(),
        ['20261211-167', '167', '146', 'DEL TA']);
    expect(all.rows.first.map((cell) => cell?.value.toString()), isNot(contains('Part name')));
  });

  test('a stage the jig did not reach stays an empty cell, not 0', () {
    final bytes = buildDayReportExcel(reportWith([
      ReportJob(
        itemId: 'a', jig: '1', partNumber: '', partName: '', qty: '', loadedAt: null,
        valuesByStage: {1: {'time': 20}, 19: {'time': 600}},
      ),
      ReportJob(
        itemId: 'b', jig: '2', partNumber: '', partName: '', qty: '', loadedAt: null,
        valuesByStage: {1: {'time': 18}},
      ),
    ]));
    final time = Excel.decodeBytes(bytes!).tables['Time (s)']!;
    expect(time.rows[2][6]?.value.toString(), '18');
    expect(time.rows[2].length < 8 || time.rows[2][7]?.value == null, isTrue);
  });
}
