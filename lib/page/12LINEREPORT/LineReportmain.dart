import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/11-01-LineRows.dart';
import '../../bloc/Cubit/NotificationEvent.dart';
import '../../config/app_config.dart';
import '../../data/global.dart';
import '../../data/mes_repository.dart';
import '../../model/stage_table.dart';
import '../../widget/common/ComLineLinkChip.dart';
import '../../widget/common/ComMesNotice.dart';
import '../../widget/common/ComBtnExportExcel.dart';
import '../../widget/common/ComReportToolbar.dart';
import '../../widget/function/import_part_csv.dart';
import '../../widget/table/ComStageTable.dart';
import 'LineReportvar.dart';

/// Every bar of one day of one line, with CSV / Excel export and CSV import of Program no. and
/// QTY. Every line uses this page; [spec] says which.
class LineReportPage extends StatelessWidget {
  const LineReportPage({Key? key, required this.spec, required this.pageNumber}) : super(key: key);
  final MesLineSpec spec;

  /// Value the page writes to `Pagememory` while it is shown.
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    // keyed by line: every line uses this same page, and without the key Flutter would keep the
    // previous line's bloc and state when the menu switches line on the same kind of page
    return BlocProvider(
      key: ValueKey(spec.line),
      create: (_) => LineRowsBloc(spec)..add(LineRowsDay(LineReportVar.selectedDate(spec.line))),
      child: BlocConsumer<LineRowsBloc, LineRowsState>(
        listenWhen: (before, now) => now.errorNumber != before.errorNumber,
        listener: (context, state) => context
            .read<BlocNotification>()
            .UpdateNotification('', state.error, enumNotificationlist.Error),
        builder: (context, state) =>
            _LineReportBody(spec: spec, pageNumber: pageNumber, state: state),
      ),
    );
  }
}

class _LineReportBody extends StatefulWidget {
  const _LineReportBody({required this.spec, required this.pageNumber, required this.state});
  final MesLineSpec spec;
  final int pageNumber;
  final LineRowsState state;

  @override
  State<_LineReportBody> createState() => _LineReportBodyState();
}

class _LineReportBodyState extends State<_LineReportBody> {
  final ScrollController _horizontal = ScrollController();

  /// Tank columns from the MES Line Recorder config: only the values each tank records.
  List<StageColumn> _stageColumns = const [];

  String get _date => LineReportVar.selectedDate(widget.spec.line);

  @override
  void initState() {
    super.initState();
    _loadStageColumns();
  }

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  Future<void> _loadStageColumns() async {
    final columns = await MesRepository.fetchStageColumns(widget.spec);
    if (columns != null && mounted) setState(() => _stageColumns = columns);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.tryParse(_date) ?? DateTime.now(),
        firstDate: DateTime(2015, 8),
        lastDate: DateTime(2101));
    if (picked == null || !mounted) return;
    setState(() => LineReportVar.selectDate(widget.spec.line, picked));
    // the picked day loads at once; Refresh reads it again later
    context.read<LineRowsBloc>().add(LineRowsDay(_date));
  }

  /// Reads the day again, and the tank list too if it failed when the page opened.
  void _refresh() {
    context.read<LineRowsBloc>().add(LineRowsDay(_date));
    if (_stageColumns.isEmpty) _loadStageColumns();
  }

  Future<void> _importNames() async {
    final result = await pickAndImportPartCsv(widget.spec);
    if (result == null || !mounted) return;
    showImportResult(result);
    context.read<LineRowsBloc>().add(LineRowsDay(_date));
  }

  @override
  Widget build(BuildContext context) {
    Pagememory = widget.pageNumber;
    final spec = widget.spec;
    final rows = widget.state.rows;
    return SizedBox(
      height: 700,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ComReportToolbar(
            date: _date,
            onPickDate: _pickDate,
            onRefresh: _refresh,
            onExportCsv: () => context.read<LineRowsBloc>().add(LineRowsExportCsv(_date)),
            excelButton: ComBtnExportExcel(spec: spec, dateOf: () => _date),
            onImport: _importNames,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(children: [
              ComLineLinkChip(spec: spec),
              const SizedBox(width: 16),
              Flexible(child: OddBarLegend(showEmptyBar: spec.oddBarRule != null)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: ComMesNotice(
              spec: spec,
              state: widget.state,
              emptyText: 'No jigs recorded on $_date. Pick another day or press Refresh.',
              retryText: 'Press Refresh to try again.',
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: true,
              interactive: true,
              thickness: 10,
              radius: const Radius.circular(20),
              child: SingleChildScrollView(
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ComStageTableHeader(
                        columns: _stageColumns,
                        showPart: spec.hasPlcPart,
                        showProgramNo: spec.showProgramNo),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(children: [
                          for (int i = 0; i < rows.length; i++)
                            ComStageTableRow(
                              columns: _stageColumns,
                              row: rows[i].raw,
                              showPart: spec.hasPlcPart,
                              showProgramNo: spec.showProgramNo,
                              index: i,
                              no: rows[i].no,
                              barNo: rows[i].barNo,
                              programNo: rows[i].programNo,
                              qty: rows[i].qty,
                              loadingTime: rows[i].loadingTime,
                              oddReason: rows[i].oddReason,
                              incomplete: rows[i].incomplete,
                            ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
