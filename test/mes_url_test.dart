import 'package:datamonitor01/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an IIS on any port proxies both PCs through its own origin', () {
    expect(AppConfig.mesUrlFor(Uri.parse('http://192.168.1.84/'), 'pc4'), 'http://192.168.1.84/mes/pc4');
    expect(AppConfig.mesUrlFor(Uri.parse('http://192.168.2.84:8080/?tv=GAMA'), 'pc3'),
        'http://192.168.2.84:8080/mes/pc3');
    expect(AppConfig.mesUrlFor(Uri.parse('https://fac01.example/'), 'pc3'), 'https://fac01.example/mes/pc3');
  });

  test('opened as localhost on the PC itself, any port, it still goes through that IIS', () {
    expect(AppConfig.mesUrlFor(Uri.parse('http://localhost/'), 'pc4'), 'http://localhost/mes/pc4');
    expect(AppConfig.mesUrlFor(Uri.parse('http://localhost:8080/?tv=AUTOCU'), 'pc3'),
        'http://localhost:8080/mes/pc3');
  });

  test('MES_URL wins over the page address', () {
    expect(AppConfig.mesUrlFor(Uri.parse('http://localhost:5000/'), 'pc4', override: 'http://localhost:8081/'),
        'http://localhost:8081/mes/pc4');
  });
}
