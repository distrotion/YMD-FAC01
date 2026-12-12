import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/BlocEvent/LoginEvent.dart';
import '../../data/global.dart';
import '../../mainBody.dart';
import '../../styles/plating_theme.dart';
import '../common/ComBrandLogo.dart';
import '../menu/nav_items.dart';

/// Top bar: menu, logo, where you are (line and page), clock, account.
class App_Bar extends StatelessWidget {
  const App_Bar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final here = navLookup(Pagememory);
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => mainScaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => mainScaffoldKey.currentState?.openDrawer(),
            child: const ComBrandLogo(height: 40),
          ),
          const SizedBox(width: 18),
          Text('Fac01 plating',
              style: PlatingText.pageTitle.copyWith(color: Colors.white, fontSize: 20)),
          const SizedBox(width: 18),
          if (here != null) _WhereChip(line: here.line.name, page: here.item.label),
          const Spacer(),
          const _Clock(),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Home',
            icon: Icon(Icons.home_rounded,
                color: Pagememory == 0 ? Colors.white38 : Colors.white),
            onPressed: Pagememory == 0 ? null : openHome,
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded, color: Colors.white70),
            onPressed: () {},
          ),
          const _AccountButton(),
          const SizedBox(width: 16),
        ],
      ),
    );
  }
}

class _WhereChip extends StatelessWidget {
  const _WhereChip({required this.line, required this.page});
  final String line;
  final String page;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(line, style: PlatingText.value.copyWith(color: PlatingColors.robot, fontSize: 13)),
          const SizedBox(width: 8),
          Text(page, style: PlatingText.body.copyWith(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: Stream.periodic(const Duration(seconds: 1)),
      builder: (context, _) {
        final now = DateTime.now();
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(DateFormat('HH:mm:ss').format(now),
                style: PlatingText.value.copyWith(color: Colors.white, fontSize: 16)),
            Text(DateFormat('EEE d MMM yyyy').format(now),
                style: PlatingText.body.copyWith(color: Colors.white60, fontSize: 11)),
          ],
        );
      },
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 48),
      onSelected: (choice) {
        if (choice == 'signout') LoginContext.read<Login_Bloc>().add(Logout());
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'signout',
          child: Row(children: [
            Icon(Icons.logout_rounded, size: 18),
            SizedBox(width: 10),
            Text('Sign out'),
          ]),
        ),
      ],
      child: const CircleAvatar(
        radius: 16,
        backgroundColor: Color(0x26FFFFFF),
        child: Icon(Icons.person_rounded, color: Colors.white, size: 19),
      ),
    );
  }
}

/// Line name for a page number; 'Main Menu' on the home page.
String namepage(int input) => navLookup(input)?.line.name ?? 'Main Menu';
