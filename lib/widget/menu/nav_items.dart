import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/ChangePageEvent.dart';
import '../../data/global.dart';
import '../../mainBody.dart';
import '../../page/page1.dart';
import '../../page/page10.dart';
import '../../page/page11.dart';
import '../../page/page12.dart';
import '../../page/page2.dart';
import '../../page/page7.dart';
import '../../page/page8.dart';
import '../../page/page9.dart';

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
  const NavLine({required this.name, required this.items});
  final String name;
  final List<NavItem> items;
}

/// Every line and page the app offers, in menu order.
final List<NavLine> navLines = [
  NavLine(name: 'AUTO SN', items: [
    NavItem(label: 'Line monitor', icon: Icons.view_week_rounded, pageNumber: 9, build: () => Page9()),
    NavItem(label: 'Dashboard', icon: Icons.table_chart_rounded, pageNumber: 1, build: () => Page1()),
    NavItem(label: 'Report', icon: Icons.summarize_rounded, pageNumber: 2, build: () => Page2()),
    NavItem(label: 'Graph', icon: Icons.show_chart_rounded, pageNumber: 11, build: () => Page11()),
  ]),
  NavLine(name: 'AUTO GAMA', items: [
    NavItem(label: 'Line monitor', icon: Icons.view_week_rounded, pageNumber: 10, build: () => Page10()),
    NavItem(label: 'Dashboard', icon: Icons.table_chart_rounded, pageNumber: 7, build: () => Page7()),
    NavItem(label: 'Report', icon: Icons.summarize_rounded, pageNumber: 8, build: () => Page8()),
    NavItem(label: 'Graph', icon: Icons.show_chart_rounded, pageNumber: 12, build: () => Page12()),
  ]),
];

/// Line and page shown for a page number, or null on the home page.
({NavLine line, NavItem item})? navLookup(int pageNumber) {
  for (final line in navLines) {
    for (final item in line.items) {
      if (item.pageNumber == pageNumber) return (line: line, item: item);
    }
  }
  return null;
}

void openNavItem(NavItem item) {
  Pagememory = item.pageNumber;
  CuPage = item.build();
  MainBodyContext.read<ChangePage_Bloc>().add(ChangePage());
}
