import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '10TREND/Trendmain.dart';

class Page12 extends StatelessWidget {
  const Page12({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const TrendPage(spec: MesLines.autoGama, title: 'AUTO GAMA graph', pageNumber: 12);
  }
}
