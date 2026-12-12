import 'package:datamonitor01/config/app_config.dart';
import 'package:datamonitor01/model/line_row.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('?tv= finds every line by its MES id, any letter case', () {
    for (final spec in MesLines.all) {
      expect(MesLines.byLine(spec.line.toLowerCase()), same(spec));
    }
    expect(MesLines.byLine('NOPE'), isNull);
  });

  test('line ids are unique and pc4 lines read the pc4 MES', () {
    expect(MesLines.all.map((s) => s.line).toSet().length, MesLines.all.length);
    expect(MesLines.autoCu.host, MesHost.pc4);
    expect(MesLines.peeling02.host, MesHost.pc4);
    expect(MesLines.autoSn.host, MesHost.pc3);
    expect(MesLines.peeling02.hasPlcPart, isFalse);
    expect(MesLines.peeling02.hasTrend, isFalse);
  });

  test('a wide row becomes a table row with "-" for missing values', () {
    final row = LineRow.fromWide(2, {
      'ItemID': '20261212-15',
      'PartNumber': '15',
      'PartName': null,
      'QTY': '0',
      'LoadingTime': null,
    });
    expect(row.no, '3');
    expect(row.itemId, '20261212-15');
    expect(row.barNo, '15');
    expect(row.programNo, '-');
    expect(row.qty, '-');
    expect(row.loadingTime, '-');
  });
}
