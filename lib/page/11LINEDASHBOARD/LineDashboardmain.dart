import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/BlocEvent/11-01-LineRows.dart';
import '../../bloc/Cubit/NotificationEvent.dart';
import '../../config/app_config.dart';
import '../../data/global.dart';
import '../../data/mes_repository.dart';
import '../../model/line_row.dart';
import '../../model/stage_table.dart';
import '../../widget/common/ComLineLinkChip.dart';
import '../../widget/common/ComMesNotice.dart';
import '../../widget/common/ComEditJobValue.dart';
import '../../widget/table/ComStageTable.dart';
import 'LineDashboardvar.dart';

/// Today's newest bars of one line, read again every few seconds. Program no. and QTY can be
/// typed in here. Every line uses this page; [spec] says which.
class LineDashboardPage extends StatelessWidget {
  const LineDashboardPage({Key? key, required this.spec, required this.pageNumber})
      : super(key: key);
  final MesLineSpec spec;

  /// Value the page writes to `Pagememory` while it is shown.
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    // keyed by line: every line uses this same page, and without the key Flutter would keep the
    // previous line's bloc and state when the menu switches line on the same kind of page
    return BlocProvider(
      key: ValueKey(spec.line),
      create: (_) => LineRowsBloc(spec)..add(LineRowsLive()),
      child: BlocBuilder<LineRowsBloc, LineRowsState>(
        builder: (context, state) =>
            _LineDashboardBody(spec: spec, pageNumber: pageNumber, state: state),
      ),
    );
  }
}

class _LineDashboardBody extends StatefulWidget {
  const _LineDashboardBody({required this.spec, required this.pageNumber, required this.state});
  final MesLineSpec spec;
  final int pageNumber;
  final LineRowsState state;

  @override
  State<_LineDashboardBody> createState() => _LineDashboardBodyState();
}

class _LineDashboardBodyState extends State<_LineDashboardBody> {
  final ScrollController _horizontal = ScrollController();
  final ScrollController _vertical = ScrollController();
  Timer? _refreshTimer;

  /// Tank columns from the MES Line Recorder config: only the values each tank records.
  List<StageColumn> _stageColumns = const [];

  @override
  void initState() {
    super.initState();
    _loadStageColumns();
    _refreshTimer = Timer.periodic(LineDashboardVar.refreshEvery, (_) {
      if (!mounted) return;
      context.read<LineRowsBloc>().add(LineRowsLive());
      // the tank list failed when the page opened (MES down): read it again until it comes
      if (_stageColumns.isEmpty) _loadStageColumns();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  Future<void> _loadStageColumns() async {
    final columns = await MesRepository.fetchStageColumns(widget.spec);
    if (columns != null && mounted) setState(() => _stageColumns = columns);
  }

  @override
  Widget build(BuildContext context) {
    Pagememory = widget.pageNumber;
    final spec = widget.spec;
    final rows = widget.state.rows;
    return SizedBox(
      height: 700,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(children: [
            ComLineLinkChip(spec: spec),
            const SizedBox(width: 16),
            Flexible(child: OddBarLegend(showEmptyBar: spec.oddBarRule != null)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: ComMesNotice(
            spec: spec,
            state: widget.state,
            emptyText: 'No bars recorded on this line today yet.',
            retryText:
                'This page tries again every ${LineDashboardVar.refreshEvery.inSeconds} s.',
          ),
        ),
        Expanded(child: Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        interactive: true,
        thickness: 10,
        radius: const Radius.circular(20),
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: Column(
            children: [
              ComStageTableHeader(
                  columns: _stageColumns,
                  showPart: spec.hasPlcPart,
                  showProgramNo: spec.showProgramNo),
              Expanded(
                child: SingleChildScrollView(
                  controller: _vertical,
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
                        onEditProgramNo: () => _editValue(
                            rows[i], 'PartName', 'Program no.', rows[i].programNo, false),
                        onEditQty: () => _editValue(rows[i], 'QTY', 'QTY', rows[i].qty, true),
                      ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      )),
      ]),
    );
  }

  /// Opens the edit popup for one value of one bar, then reads the table again.
  Future<void> _editValue(
      LineRow row, String field, String label, String current, bool numbersOnly) async {
    final saved = await showEditJobValue(
      context,
      spec: widget.spec,
      itemId: row.itemId,
      barNo: row.barNo,
      field: field,
      fieldLabel: label,
      current: current,
      numbersOnly: numbersOnly,
    );
    if (!saved || !mounted) return;
    context
        .read<BlocNotification>()
        .UpdateNotification('', '$label saved for bar ${row.barNo}', enumNotificationlist.Success);
    context.read<LineRowsBloc>().add(LineRowsLive());
  }
}
