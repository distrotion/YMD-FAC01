import 'package:flutter/material.dart';

import '../../bloc/BlocEvent/11-01-LineRows.dart';
import '../../config/app_config.dart';
import '../../styles/plating_theme.dart';

/// One line above a line's table saying why it is empty or out of date, so a page never sits blank:
/// still reading, no reply from MES (with what is shown instead), or nothing recorded.
class ComMesNotice extends StatelessWidget {
  const ComMesNotice({
    Key? key,
    required this.spec,
    required this.state,
    required this.emptyText,
    required this.retryText,
  }) : super(key: key);

  final MesLineSpec spec;
  final LineRowsState state;

  /// Shown when MES answered but has no bars.
  final String emptyText;

  /// How the page tries again, e.g. "This page tries again every 5 s."
  final String retryText;

  @override
  Widget build(BuildContext context) {
    if (state.failed) {
      final shown = state.rows.isEmpty || state.lastReadAt == null
          ? 'Nothing can be shown until it answers.'
          : 'The table shows what was read at ${_clock(state.lastReadAt!)}.';
      return _Notice(
        icon: Icons.wifi_off_rounded,
        color: PlatingColors.alarm,
        text: 'No reply from KPE MES on ${spec.host}. $shown $retryText',
      );
    }
    if (!state.loaded) {
      return _Notice(
        icon: Icons.hourglass_top_rounded,
        color: PlatingColors.inkSoft,
        text: 'Reading from KPE MES on ${spec.host}.',
      );
    }
    if (state.rows.isEmpty) {
      return _Notice(icon: Icons.info_outline_rounded, color: PlatingColors.inkSoft, text: emptyText);
    }
    return const SizedBox.shrink();
  }

  static String _clock(DateTime time) =>
      [time.hour, time.minute, time.second].map((part) => '$part'.padLeft(2, '0')).join(':');
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: PlatingText.body.copyWith(color: color, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
