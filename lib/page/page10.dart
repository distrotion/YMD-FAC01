import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '09LINEMONITOR/LineMonitormain.dart';

class Page10 extends StatelessWidget {
  const Page10({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const LineMonitorPage(
        spec: MesLines.autoGama, title: 'AUTO GAMA line monitor', pageNumber: 10);
  }
}
