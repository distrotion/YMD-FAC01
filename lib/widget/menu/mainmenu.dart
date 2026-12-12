import 'package:flutter/material.dart';

import '../../data/global.dart';
import '../../styles/plating_theme.dart';
import '../common/ComBrandLogo.dart';
import '../common/ComPoweredByKpe.dart';
import 'nav_items.dart';

late BuildContext MenuContext;

/// Side menu: every line with its pages; the page on screen is marked.
class MainMenu extends StatefulWidget {
  MainMenu({Key? key}) : super(key: key);

  @override
  _MainMenuState createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  /// Lines shown open. The menu starts folded, with only the line of the page on screen open
  /// (four lines of pages do not fit); a tap on a line name opens or closes it.
  late final Set<String> _open = {
    for (final line in navLines)
      if (line.items.any((item) => item.pageNumber == Pagememory)) line.name,
  };

  @override
  Widget build(BuildContext context) {
    MenuContext = context;
    return Drawer(
      width: 272,
      backgroundColor: PlatingColors.ink,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
              child: Align(alignment: Alignment.centerLeft, child: ComBrandLogo(height: 48)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 20, 18),
              child: Text('Factory 01 plating lines',
                  style: PlatingText.body.copyWith(color: Colors.white70)),
            ),
            const Divider(color: Color(0x22FFFFFF), height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  for (final line in navLines) ...[
                    _LineHeader(
                      name: line.name,
                      open: _open.contains(line.name),
                      onTap: () => setState(() {
                        if (!_open.remove(line.name)) _open.add(line.name);
                      }),
                    ),
                    if (_open.contains(line.name))
                      for (final item in line.items)
                        _MenuItem(item: item, active: item.pageNumber == Pagememory),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const Divider(color: Color(0x22FFFFFF), height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Data from KPE MES on pc3 and pc4',
                      style: PlatingText.body.copyWith(color: Colors.white38, fontSize: 12)),
                  const SizedBox(height: 12),
                  const ComPoweredByKpe(onDark: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineHeader extends StatelessWidget {
  const _LineHeader({required this.name, required this.open, required this.onTap});
  final String name;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(name,
                  style: PlatingText.value
                      .copyWith(color: Colors.white, fontSize: 13, letterSpacing: 1.2)),
            ),
            Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: Colors.white54, size: 20),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.item, required this.active});
  final NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : Colors.white70;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
      child: Material(
        color: active ? const Color(0x1FFFFFFF) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => openNavItem(item),
          child: SizedBox(
            height: 42,
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 20,
                  decoration: BoxDecoration(
                    color: active ? PlatingColors.robot : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(item.icon, size: 19, color: color),
                const SizedBox(width: 12),
                Text(item.label,
                    style: PlatingText.body.copyWith(
                        color: color,
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
