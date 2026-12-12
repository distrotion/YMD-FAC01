import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/Cubit/LineLinkCubit.dart';
import '../../config/app_config.dart';
import '../../model/line_link.dart';
import '../../styles/plating_theme.dart';

/// Pill with the PLC / MES status of one line, from [LineLinkCubit].
class ComLineLinkChip extends StatelessWidget {
  const ComLineLinkChip({Key? key, required this.spec, this.large = false}) : super(key: key);
  final MesLineSpec spec;

  /// Bigger text for the TV view.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final link = context.select<LineLinkCubit, LineLink>(
        (cubit) => cubit.state[spec.line] ?? LineLink.checking);
    final (String text, Color color) = switch (link) {
      LineLink.online => ('PLC online', PlatingColors.live),
      LineLink.plcOffline => ('PLC offline', PlatingColors.alarm),
      LineLink.mesUnreachable => ('No reply from MES on ${spec.host}', PlatingColors.alarm),
      LineLink.checking => ('Checking PLC', PlatingColors.inkSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
              link == LineLink.mesUnreachable
                  ? Icons.wifi_off_rounded
                  : Icons.precision_manufacturing_rounded,
              size: large ? 18 : 15,
              color: color),
          const SizedBox(width: 6),
          Text(text,
              style: PlatingText.body.copyWith(
                  color: color, fontWeight: FontWeight.w600, fontSize: large ? 15 : 13)),
        ],
      ),
    );
  }
}
