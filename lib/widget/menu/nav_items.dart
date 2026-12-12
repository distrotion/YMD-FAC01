import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/ChangePageEvent.dart';
import '../../data/global.dart';
import '../../mainBody.dart';
import '../../config/app_config.dart';
import '../../page/09LINEMONITOR/LineMonitormain.dart';
import '../../page/10TREND/Trendmain.dart';
import '../../page/11LINEDASHBOARD/LineDashboardmain.dart';
import '../../page/12LINEREPORT/LineReportmain.dart';
import '../../page/page0.dart';

/// One page of a line, as the menu, the home page and the app bar name it.
class NavItem {
  const NavItem(
      {required this.label, required this.icon, required this.pageNumber, required this.build});
  final String label;
  final IconData icon;

  /// Value the page writes to `Pagememory` while it is shown.
  final int pageNumber;
  final Widget Function() build;
}

class NavLine {
  const NavLine({required this.name, required this.spec, required this.items});
  final String name;
  final MesLineSpec spec;
  final List<NavItem> items;
}

/// Every line and page the app offers, in menu order. Page numbers stay fixed: they are what
/// `Pagememory` and the menu highlight use.
final List<NavLine> navLines = [
  _lineNav(MesLines.autoSn, monitor: 9, dashboard: 1, report: 2, graph: 11),
  _lineNav(MesLines.autoGama, monitor: 10, dashboard: 7, report: 8, graph: 12),
  _lineNav(MesLines.autoCu, monitor: 13, dashboard: 3, report: 4, graph: 14),
  _lineNav(MesLines.peeling02, monitor: 15, dashboard: 5, report: 6),
];

/// The pages of one line; the Graph page only when MES records datalogs for it.
NavLine _lineNav(MesLineSpec spec,
    {required int monitor, required int dashboard, required int report, int? graph}) {
  return NavLine(name: spec.label, spec: spec, items: [
    NavItem(
        label: 'Line monitor',
        icon: Icons.view_week_rounded,
        pageNumber: monitor,
        build: () => LineMonitorPage(spec: spec, title: spec.label, pageNumber: monitor)),
    NavItem(
        label: 'Dashboard',
        icon: Icons.table_chart_rounded,
        pageNumber: dashboard,
        build: () => LineDashboardPage(spec: spec, pageNumber: dashboard)),
    NavItem(
        label: 'Report',
        icon: Icons.summarize_rounded,
        pageNumber: report,
        build: () => LineReportPage(spec: spec, pageNumber: report)),
    if (spec.hasTrend && graph != null)
      NavItem(
          label: 'Graph',
          icon: Icons.show_chart_rounded,
          pageNumber: graph,
          build: () => TrendPage(spec: spec, title: '${spec.label} graph', pageNumber: graph)),
  ]);
}

/// Line and page shown for a page number, or null on the home page.
({NavLine line, NavItem item})? navLookup(int pageNumber) {
  for (final line in navLines) {
    for (final item in line.items) {
      if (item.pageNumber == pageNumber) return (line: line, item: item);
    }
  }
  return null;
}

/// Back to the home page: one card per line.
void openHome() {
  Pagememory = 0;
  CuPage = const Page0();
  MainBodyContext.read<ChangePage_Bloc>().add(ChangePage());
}

void openNavItem(NavItem item) {
  Pagememory = item.pageNumber;
  CuPage = item.build();
  MainBodyContext.read<ChangePage_Bloc>().add(ChangePage());
}
