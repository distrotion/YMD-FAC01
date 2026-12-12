import 'package:datamonitor01/data/mes_repository.dart';
import 'package:datamonitor01/model/stage_table.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const time = StageValue(key: 'time', label: 'Time', decimals: 0);
  const amp = StageValue(key: 'amp', label: 'A', decimals: 0);

  Map<String, dynamic> rowWith(Map<String, dynamic> values) => {
        MesRepository.stageValuesKey: {'1': values},
      };

  test('a negative timer reads "stopped"', () {
    expect(MesRepository.stageText(rowWith({'time': -22108}), '1', time), 'stopped');
  });

  test('a normal timer reads as whole seconds, zero as "-"', () {
    expect(MesRepository.stageText(rowWith({'time': 310.4}), '1', time), '310');
    expect(MesRepository.stageText(rowWith({'time': 0}), '1', time), '-');
  });

  test('only the timer is replaced: other negative values stay numbers', () {
    expect(MesRepository.stageText(rowWith({'amp': -3}), '1', amp), '-3');
  });
}
