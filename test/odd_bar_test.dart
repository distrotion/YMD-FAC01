import 'package:datamonitor01/config/app_config.dart';
import 'package:datamonitor01/data/odd_bar.dart';
import 'package:flutter_test/flutter_test.dart';

/// One PEELING02 bar: station -> time (s), and whether it left the line.
class _Bar {
  const _Bar(this.times, {this.finished = true, this.incomplete = false});
  final Map<String, num> times;
  final bool finished;
  final bool incomplete;
}

/// Typical PEELING02 times (old LineDataPelling02 data), Electro Cyanide in tank [cyanide].
_Bar _normal(String cyanide, {Map<String, num> change = const {}, bool finished = true}) =>
    _Bar({'1': 10310, '2': 6, '3': 12, '4': 252, '5': 11, '6': 11, cyanide: 1375, ...change},
        finished: finished);

Map<int, String> _check(List<_Bar> bars) => findOddBars<_Bar>(
      bars,
      MesLines.peeling02.oddBarRule!,
      timeOf: (bar, station) => bar.times[station],
      finishedOf: (bar) => bar.finished,
      skipOf: (bar) => bar.incomplete,
    );

void main() {
  test('normal bars in rotation through tanks 7-10 are not flagged', () {
    expect(_check([_normal('7'), _normal('8'), _normal('9'), _normal('10'), _normal('7')]), isEmpty);
  });

  test('a short rinse a few seconds off is normal: the 30 s floor', () {
    expect(_check([_normal('7'), _normal('8'), _normal('9', change: {'2': 30})]), isEmpty);
  });

  test('a tank far from its usual time is flagged, with the tank in the reason', () {
    final odd = _check([_normal('7'), _normal('8'), _normal('9'), _normal('10', change: {'4': 20})]);
    expect(odd.keys, [3]);
    expect(odd[3], contains('tank 4 20 s (usual 252 s)'));
  });

  test('a line stop (22000 s overnight) is flagged too', () {
    final odd = _check([_normal('7'), _normal('8'), _normal('9', change: {'1': 22000})]);
    expect(odd.keys, [2]);
  });

  test('a finished bar with no Electro Cyanide time is flagged; a running one is not', () {
    final skipped = Map<String, num>.from(_normal('7').times)..remove('7');
    final odd = _check([
      _normal('7'),
      _normal('8'),
      _Bar(skipped),
      _Bar(skipped, finished: false),
    ]);
    expect(odd.keys, [2]);
    expect(odd[2], contains('no time in any Electro Cyanide tank'));
  });

  test('zero times count as no time and are not compared', () {
    expect(_check([_normal('7'), _normal('8', change: {'5': 0})]), isEmpty);
  });

  test('an incomplete record is never flagged, but its times still count as usual times', () {
    final skipped = Map<String, num>.from(_normal('7', change: {'4': 20}).times)..remove('7');
    expect(_check([_normal('7'), _normal('8'), _Bar(skipped, incomplete: true)]), isEmpty);
  });
}
