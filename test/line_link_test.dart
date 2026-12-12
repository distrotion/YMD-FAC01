import 'package:datamonitor01/data/mes_repository.dart';
import 'package:datamonitor01/model/line_link.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _values({required bool connected, Object? online}) => {
      'AUTOCU': {
        'connected': connected,
        'tags': {
          if (online != null) '__online': {'value': online, 'quality': 'good'},
        },
      },
    };

void main() {
  test('connected and __online 1 is online', () {
    expect(MesRepository.lineLinkOf(_values(connected: true, online: 1), 'AUTOCU'),
        LineLink.online);
  });

  test('not connected, or __online 0, is PLC offline', () {
    expect(MesRepository.lineLinkOf(_values(connected: false, online: 1), 'AUTOCU'),
        LineLink.plcOffline);
    expect(MesRepository.lineLinkOf(_values(connected: true, online: 0), 'AUTOCU'),
        LineLink.plcOffline);
  });

  test('a device MES does not list is PLC offline, not a network fault', () {
    expect(MesRepository.lineLinkOf(_values(connected: true, online: 1), 'GAMA'),
        LineLink.plcOffline);
    expect(MesRepository.lineLinkOf('not json', 'AUTOCU'), LineLink.plcOffline);
  });
}
