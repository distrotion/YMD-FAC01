import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '09LINEMONITOR/LineMonitormain.dart';

class Page9 extends StatelessWidget {
  const Page9({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const LineMonitorPage(
        spec: MesLines.autoSn, title: 'AUTO SN line monitor', pageNumber: 9);
  }
}
