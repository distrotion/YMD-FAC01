import 'package:datamonitor01/bloc/BlocEvent/11-01-LineRows.dart';
import 'package:datamonitor01/model/line_row.dart';
import 'package:flutter_test/flutter_test.dart';

LineRow _row(String bar) => LineRow.fromWide(0, {'ItemID': bar, 'ItemNO': bar});

void main() {
  test('a new page is reading, not failed, until MES answers', () {
    const state = LineRowsState();
    expect(state.loaded, isFalse);
    expect(state.failed, isFalse);
  });

  test('no answer keeps the rows of the same day and says when they were read', () {
    final read = const LineRowsState().withRows([_row('7')], date: '2026-12-10');
    final down = read.noAnswer('Cannot load data from MES');
    expect(down.failed, isTrue);
    expect(down.rows, hasLength(1));
    expect(down.lastReadAt, read.lastReadAt);
    expect(down.errorNumber, read.errorNumber + 1);
  });

  test('no answer for another day drops the old day rows', () {
    final read = const LineRowsState().withRows([_row('7')], date: '2026-12-10');
    final down = read.noAnswer('Cannot load data from MES', keepRows: false);
    expect(down.rows, isEmpty);
    expect(down.lastReadAt, isNull);
  });

  test('the silent live refresh fails without a notification, and recovers', () {
    final read = const LineRowsState().withRows([_row('7')]);
    final down = read.noAnswer('No reply from MES', notify: false);
    expect(down.failed, isTrue);
    expect(down.errorNumber, read.errorNumber);
    final back = down.answered();
    expect(back.failed, isFalse);
    expect(back.rows, hasLength(1));
  });
}
