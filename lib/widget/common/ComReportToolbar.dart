import 'package:flutter/material.dart';

import '../../styles/plating_theme.dart';

/// Top bar of a report page: the day being looked at, then what can be done with that day.
class ComReportToolbar extends StatelessWidget {
  const ComReportToolbar({
    Key? key,
    required this.date,
    required this.onPickDate,
    required this.onRefresh,
    required this.onExportCsv,
    required this.excelButton,
    this.onImport,
  }) : super(key: key);

  /// Day shown, `YYYY-MM-DD`.
  final String date;
  /// Picking a day loads it at once.
  final VoidCallback onPickDate;

  /// Reads the shown day again (bars still running get new tank times).
  final VoidCallback onRefresh;
  final VoidCallback onExportCsv;
  final Widget excelButton;

  /// Import of part names and QTY from a CSV file; the button is hidden when null.
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: PlatingColors.panel,
        border: Border(bottom: BorderSide(color: PlatingColors.line)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _DateChip(date: date, onTap: onPickDate),
          ComToolbarButton(
              icon: Icons.refresh_rounded, label: 'Refresh', filled: true, onTap: onRefresh),
          const SizedBox(width: 14),
          ComToolbarButton(
              icon: Icons.description_outlined, label: 'Export CSV', onTap: onExportCsv),
          excelButton,
          if (onImport != null) ...[
            const SizedBox(width: 14),
            ComToolbarButton(
                icon: Icons.upload_file_outlined, label: 'Import names and QTY', onTap: onImport!),
          ],
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date, required this.onTap});
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PlatingColors.floor,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_today_rounded, size: 16, color: PlatingColors.ink),
              const SizedBox(width: 8),
              Text(date, style: PlatingText.value.copyWith(fontSize: 15, letterSpacing: 0.3)),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_drop_down_rounded, size: 20, color: PlatingColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Button used in page toolbars. [filled] marks the main action of the bar.
class ComToolbarButton extends StatelessWidget {
  const ComToolbarButton({
    Key? key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.busy = false,
  }) : super(key: key);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  /// Shows a spinner instead of the icon while the action runs.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : PlatingColors.ink;
    return Material(
      color: filled ? PlatingColors.ink : PlatingColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: filled ? BorderSide.none : const BorderSide(color: PlatingColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 17,
                height: 17,
                child: busy
                    ? CircularProgressIndicator(strokeWidth: 2, color: foreground)
                    : Icon(icon, size: 17, color: foreground),
              ),
              const SizedBox(width: 8),
              Text(label,
                  style: PlatingText.value
                      .copyWith(fontSize: 14, color: foreground, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
