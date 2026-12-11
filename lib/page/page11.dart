import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '10TREND/Trendmain.dart';

class Page11 extends StatelessWidget {
  const Page11({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const TrendPage(spec: MesLines.autoSn, title: 'AUTO SN graph', pageNumber: 11);
  }
}
