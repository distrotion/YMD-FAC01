import '../widget/common/ComLineLinkChip.dart';
import 'package:flutter/material.dart';

import '../data/global.dart';
import '../styles/plating_theme.dart';
import '../widget/common/ComBrandLogo.dart';
import '../widget/common/ComPoweredByKpe.dart';
import '../widget/menu/nav_items.dart';

class Page0 extends StatelessWidget {
  const Page0({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Page0Body();
  }
}

/// Home page: one card per line, each page of the line one click away.
class Page0Body extends StatelessWidget {
  const Page0Body({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Pagememory = 0;
    return Container(
      color: PlatingColors.floor,
      width: double.infinity,
      height: double.infinity,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(40, 40, 40, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ComBrandLogo(height: 64),
                const SizedBox(height: 22),
                Text('Plating lines, factory 01',
                    style: PlatingText.pageTitle.copyWith(fontSize: 28)),
                const SizedBox(height: 6),
                Text(
                    'Pick a line and what you want to see. Live data comes from KPE MES on pc3 and pc4.',
                    style: PlatingText.body.copyWith(fontSize: 15)),
                const SizedBox(height: 28),
                Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [for (final line in navLines) _LineCard(line: line)],
                ),
                const SizedBox(height: 36),
                const ComPoweredByKpe(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.line});
  final NavLine line;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 470,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: PlatingColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PlatingColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 4, height: 22, color: PlatingColors.robot),
              const SizedBox(width: 10),
              Text(line.name, style: PlatingText.pageTitle.copyWith(fontSize: 20)),
              const Spacer(),
              ComLineLinkChip(spec: line.spec),
            ],
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3.4,
            children: [for (final item in line.items) _PageButton(item: item)],
          ),
        ],
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({required this.item});
  final NavItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PlatingColors.floor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => openNavItem(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(item.icon, size: 22, color: PlatingColors.ink),
              const SizedBox(width: 12),
              Text(item.label, style: PlatingText.value.copyWith(fontSize: 15)),
              const Spacer(),
              const Icon(Icons.chevron_right_rounded, color: PlatingColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
