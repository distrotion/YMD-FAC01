import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:datamonitor01/data/mes_repository.dart';
import 'package:datamonitor01/widget/function/decode_csv_bytes.dart';

void main() {
  const header = 'NO,Item,PartNO,PartName,QTY,LoadingTime01,02 Degreasing-1/1 Temp';

  test('export file with a BOM and only "-" cells saves nothing', () {
    final bytes = Uint8List.fromList(
        [0xEF, 0xBB, 0xBF, ...utf8.encode('$header\r\n1,20261211-3,3,-,-,11/12/2026 06:40,-\r\n')]);
    final parsed = MesRepository.parsePartCsv(decodeCsvBytes(bytes));
    expect(parsed.rows, isEmpty);
    expect(parsed.message, contains('Nothing was saved'));
  });

  test('filled rows are read, empty and "-" cells are skipped', () {
    final parsed = MesRepository.parsePartCsv('$header\n'
        '1,20261211-3,3,"AB-12, rev 2",40,x,1\n'
        '2,20261211-2,2,-,25,x,1\n'
        '3,20261211-1,1,,,x,1\n');
    expect(parsed.rows.length, 2);
    expect(parsed.rows[0].itemId, '20261211-3');
    expect(parsed.rows[0].values, {'PartName': 'AB-12, rev 2', 'QTY': '40'});
    expect(parsed.rows[1].values, {'QTY': '25'});
  });

  test('Excel Thai CSV (Windows-874) with ; separator', () {
    final text = header.replaceAll(',', ';') + '\r\n1;20261211-3;3;';
    final thai = [0xA1, 0xD2, 0xC3]; // "การ" in Windows-874
    final bytes = Uint8List.fromList(
        [...latin1.encode(text), ...thai, ...latin1.encode(';12;x;1\r\n')]);
    final parsed = MesRepository.parsePartCsv(decodeCsvBytes(bytes));
    expect(parsed.rows.single.values, {'PartName': 'การ', 'QTY': '12'});
  });

  test('report export edited by hand: BOM + CRLF + filled rows', () {
    final bytes = Uint8List.fromList([
      0xEF, 0xBB, 0xBF,
      ...utf8.encode('$header\r\n'
          '4,20261211-190,190,-,-,11/12/2026 05:22,60.2\r\n'
          '5,20261211-189,189,test1,11,11/12/2026 05:08,60.2\r\n'),
    ]);
    final parsed = MesRepository.parsePartCsv(decodeCsvBytes(bytes));
    expect(parsed.rows.single.itemId, '20261211-189');
    expect(parsed.rows.single.values, {'PartName': 'test1', 'QTY': '11'});
  });
}
