import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/Cubit/NotificationEvent.dart';
import '../../config/app_config.dart';
import '../../data/global.dart';
import '../../data/mes_repository.dart';
import '../function/download_csv.dart';
import '../function/export_excel.dart';
import 'ComReportToolbar.dart';

/// "Export to Excel" button of a report page: one day of one line, one sheet per kind of value.
class ComBtnExportExcel extends StatefulWidget {
  const ComBtnExportExcel({Key? key, required this.spec, required this.dateOf}) : super(key: key);

  final MesLineSpec spec;

  /// Returns the day picked on the page as `YYYY-MM-DD`; empty means today.
  final String Function() dateOf;

  @override
  State<ComBtnExportExcel> createState() => _ComBtnExportExcelState();
}

class _ComBtnExportExcelState extends State<ComBtnExportExcel> {
  bool _working = false;

  Future<void> _export() async {
    if (_working) return;
    setState(() => _working = true);
    final date = widget.dateOf();
    final report = await MesRepository.fetchDayReport(widget.spec, date: date);
    if (!mounted) return;
    setState(() => _working = false);

    final notifier = BlocProvider.of<BlocNotification>(contextGB);
    if (report == null) {
      notifier.UpdateNotification("", "Cannot load data from MES", enumNotificationlist.Error);
      return;
    }
    if (report.jobs.isEmpty) {
      notifier.UpdateNotification("", "No jigs recorded on this day", enumNotificationlist.Error);
      return;
    }
    final key = report.dateKey;
    final day = '${key.substring(0, 4)}-${key.substring(4, 6)}-${key.substring(6, 8)}';
    List<int>? bytes;
    try {
      bytes = buildDayReportExcel(report);
    } catch (error, stack) {
      debugPrint('excel export failed: $error\n$stack');
      bytes = null;
    }
    if (bytes == null) {
      notifier.UpdateNotification("", "Cannot build the Excel file", enumNotificationlist.Error);
      return;
    }
    downloadBytes('DATA ${widget.spec.line} $day.xlsx', bytes,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  }

  @override
  Widget build(BuildContext context) {
    return ComToolbarButton(
      icon: Icons.grid_on_rounded,
      label: _working ? 'Preparing Excel' : 'Export Excel',
      busy: _working,
      onTap: _export,
    );
  }
}
