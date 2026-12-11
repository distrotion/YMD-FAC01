import 'package:datamonitor01/data/bar_order.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> bar(int carrier, int enterMs, int? firstStation) => {
      'job_key': 'LINE|20261210||$carrier',
      'carrier': '$carrier',
      'enter_at': '$enterMs',
      'steps': firstStation == null ? [] : [{'station': '$firstStation'}],
    };

List<String> ordered(List<Map<String, dynamic>> bars) =>
    sortBarsOldestFirst(bars).map((b) => '${b['carrier']}').toList();

void main() {
  const start = 1796900000000;

  test('AUTOTIN 18:31 burst: bars found seconds apart follow their place on the line', () {
    final bars = [
      bar(82, start + 900, 42), bar(84, start + 300, 32), bar(89, start + 1200, 5),
      bar(91, start, 1), bar(83, start + 2500, 31), bar(86, start + 700, 20),
      bar(90, start + 4000, 3), bar(85, start + 100, 30), bar(88, start + 3100, 6),
      bar(87, start + 8000, 15), bar(92, start + 240000, 1), bar(93, start + 660000, 1),
    ];
    expect(ordered(bars), ['82', '83', '84', '85', '86', '87', '88', '89', '90', '91', '92', '93']);
  });

  test('GAMA 18:46 burst at the start of the line', () {
    final bars = [bar(4, start + 50, 1), bar(1, start + 10, 4), bar(3, start + 30, 1), bar(2, start + 20, 2)];
    expect(ordered(bars), ['1', '2', '3', '4']);
  });

  test('normal loads follow entry time, also when bar numbers wrap', () {
    final bars = [bar(1, start + 3480000, 1), bar(190, start, 1), bar(2, start + 4080000, 1)];
    expect(ordered(bars), ['190', '1', '2']);
  });

  test('same bars in any input order give the same result', () {
    final bars = [bar(5, start, 3), bar(6, start + 500, 9), bar(7, start + 900, null), bar(8, start + 600000, 1)];
    expect(ordered(bars), ordered(bars.reversed.toList()));
  });
}
