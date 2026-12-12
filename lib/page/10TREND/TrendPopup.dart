import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/Cubit/TrendWindowCubit.dart';
import '../../model/trend.dart';
import '../../styles/plating_theme.dart';
import '../../widget/GRAPH/ComTrendChart.dart';
import '../../widget/function/export_trend.dart';
import 'Trendvar.dart';

/// Opens one channel large: point at the line to read time and value, drag it sideways (or use
/// the arrows) to go back in time, or pick a whole day.
Future<void> showTrendPopup(
  BuildContext context, {
  required MesLineSpec line,
  required TrendLog log,
  required Color color,
  required int fromMs,
  required int toMs,
}) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x99091526),
    builder: (_) => BlocProvider(
      create: (_) => TrendWindowCubit(spec: line, logId: log.id, fromMs: fromMs, toMs: toMs),
      child: _TrendPopup(line: line, log: log, color: color),
    ),
  );
}

class _TrendPopup extends StatefulWidget {
  const _TrendPopup({required this.line, required this.log, required this.color});
  final MesLineSpec line;
  final TrendLog log;
  final Color color;

  @override
  State<_TrendPopup> createState() => _TrendPopupState();
}

class _TrendPopupState extends State<_TrendPopup> {
  final GlobalKey _pictureKey = GlobalKey();
  double? _dragStartX;
  double _dragDx = 0;

  String get _tag => widget.log.series.first.tag;
  String get _unit => TrendVAR.unitOf(widget.log.kind);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    return Dialog(
      insetPadding: const EdgeInsets.all(28),
      backgroundColor: PlatingColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: SizedBox(
        width: screen.width.clamp(360.0, 1400.0).toDouble(),
        height: (screen.height - 56).clamp(420.0, 820.0).toDouble(),
        child: BlocBuilder<TrendWindowCubit, TrendWindowState>(
          builder: (context, state) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _titleRow(context, state),
                const SizedBox(height: 14),
                _controls(context, state),
                const SizedBox(height: 14),
                Expanded(child: _chart(context, state)),
                const SizedBox(height: 8),
                Text(
                  'Point at the line to read the time and value. Drag the chart sideways to move in time.',
                  style: PlatingText.body.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleRow(BuildContext context, TrendWindowState state) {
    final points = state.data?.pointsByTag[_tag] ?? const <TrendPoint>[];
    final shown = points.where((p) => p.ms >= state.fromMs && p.ms <= state.toMs).toList();
    String? summary;
    if (shown.isNotEmpty) {
      var low = shown.first.value, high = shown.first.value;
      for (final point in shown) {
        if (point.value < low) low = point.value;
        if (point.value > high) high = point.value;
      }
      summary = 'Lowest ${formatTrendValue(low)} $_unit · highest ${formatTrendValue(high)} $_unit';
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(width: 5, height: 28, color: widget.color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.log.title,
                  style: PlatingText.pageTitle.copyWith(fontSize: 20),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(
                [
                  '${widget.line.line} · ${TrendVAR.titleOf(widget.log.kind)}',
                  if (summary != null) summary,
                ].join('   '),
                style: PlatingText.body,
              ),
            ],
          ),
        ),
        _ActionButton(
          icon: Icons.image_outlined,
          label: 'Save picture',
          onTap: () => downloadPng(_pictureKey, '${_fileStem(state)}.png'),
        ),
        const SizedBox(width: 8),
        _ActionButton(
          icon: Icons.table_rows_outlined,
          label: 'Save CSV',
          onTap: shown.isEmpty
              ? null
              : () => downloadTrendCsv(
                    fileName: '${_fileStem(state)}.csv',
                    label: widget.log.title,
                    unit: _unit,
                    points: points,
                    fromMs: state.fromMs,
                    toMs: state.toMs,
                  ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, color: PlatingColors.ink),
        ),
      ],
    );
  }

  Widget _controls(BuildContext context, TrendWindowState state) {
    final cubit = context.read<TrendWindowCubit>();
    final from = DateTime.fromMillisecondsSinceEpoch(state.fromMs);
    final to = DateTime.fromMillisecondsSinceEpoch(state.toMs);
    final sameDay = from.year == to.year && from.month == to.month && from.day == to.day;
    final windowText = sameDay
        ? '${DateFormat('d MMM yyyy').format(from)}   ${DateFormat('HH:mm').format(from)} – ${DateFormat('HH:mm').format(to)}'
        : '${DateFormat('d MMM HH:mm').format(from)} – ${DateFormat('d MMM HH:mm').format(to)}';
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final span in TrendVAR.popupSpans.entries)
          _Pill(
            label: span.key,
            selected: state.spanMs == span.value.inMilliseconds,
            onTap: () => cubit.setSpan(span.value),
          ),
        const SizedBox(width: 10),
        _IconPill(icon: Icons.chevron_left_rounded, tooltip: 'Earlier', onTap: () => cubit.shift(-0.5)),
        InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => _pickDay(context, from),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              border: Border.all(color: PlatingColors.line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_month_rounded, size: 16, color: PlatingColors.ink),
                const SizedBox(width: 8),
                Text(windowText, style: PlatingText.body.copyWith(color: PlatingColors.ink, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        _IconPill(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Later',
          onTap: state.toMs >= nowMs ? null : () => cubit.shift(0.5),
        ),
        _Pill(label: 'Now', selected: false, onTap: state.toMs >= nowMs - 60000 ? null : cubit.toNow),
        if (state.loading)
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        if (!state.loading && !state.online)
          Text('No reply from MES', style: PlatingText.body.copyWith(color: PlatingColors.alarm)),
      ],
    );
  }

  Widget _chart(BuildContext context, TrendWindowState state) {
    final data = state.data;
    Widget chart;
    if (data == null) {
      chart = Center(
          child: Text(state.loading ? 'Reading values.' : 'No reply from MES.', style: PlatingText.body));
    } else {
      chart = ComTrendChart(
        points: data.pointsByTag[_tag] ?? const [],
        fromMs: state.fromMs,
        toMs: state.toMs,
        color: widget.color,
        zeroBased: TrendVAR.zeroBasedKinds.contains(widget.log.kind),
        unit: _unit,
        interactive: true,
      );
    }

    // Raw pointer events, so dragging does not fight the chart's own hover and touch handling.
    return LayoutBuilder(
      builder: (context, box) => Listener(
        onPointerDown: (event) {
          if (event.kind == PointerDeviceKind.mouse && event.buttons != kPrimaryMouseButton) return;
          _dragStartX = event.position.dx;
          _dragDx = 0;
        },
        onPointerMove: (event) {
          if (_dragStartX != null) setState(() => _dragDx = event.position.dx - _dragStartX!);
        },
        onPointerUp: (_) => _endDrag(context, box.maxWidth),
        onPointerCancel: (_) => setState(() {
          _dragStartX = null;
          _dragDx = 0;
        }),
        child: RepaintBoundary(
          key: _pictureKey,
          child: Container(
            color: PlatingColors.panel,
            padding: const EdgeInsets.fromLTRB(4, 8, 12, 4),
            child: Transform.translate(offset: Offset(_dragDx, 0), child: chart),
          ),
        ),
      ),
    );
  }

  void _endDrag(BuildContext context, double width) {
    final dx = _dragDx;
    setState(() {
      _dragStartX = null;
      _dragDx = 0;
    });
    if (dx.abs() < 24 || width <= 0) return;
    // Dragging right brings earlier time into view.
    final share = -dx / width;
    final cubit = context.read<TrendWindowCubit>();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (share > 0 && cubit.state.toMs >= nowMs) return;
    cubit.shift(share);
  }

  Future<void> _pickDay(BuildContext context, DateTime shown) async {
    final cubit = context.read<TrendWindowCubit>();
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: shown.isAfter(today) ? today : shown,
      firstDate: today.subtract(const Duration(days: TrendVAR.keptDays)),
      lastDate: today,
      helpText: 'Show one whole day',
    );
    if (picked != null) cubit.showDay(picked);
  }

  String _fileStem(TrendWindowState state) {
    final from = DateFormat('yyyyMMdd-HHmm').format(DateTime.fromMillisecondsSinceEpoch(state.fromMs));
    final to = DateFormat('yyyyMMdd-HHmm').format(DateTime.fromMillisecondsSinceEpoch(state.toMs));
    return '${fileNamePart(widget.line.line)}_${fileNamePart(widget.log.title)}_${from}_$to';
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: selected ? PlatingColors.ink : PlatingColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: selected ? PlatingColors.ink : PlatingColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: PlatingText.body.copyWith(
              color: selected
                  ? Colors.white
                  : enabled
                      ? PlatingColors.ink
                      : PlatingColors.line,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  const _IconPill({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: PlatingColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: PlatingColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(icon, size: 22, color: onTap == null ? PlatingColors.line : PlatingColors.ink),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: PlatingColors.ink,
        side: const BorderSide(color: PlatingColors.line),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}
