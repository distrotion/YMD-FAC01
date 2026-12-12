import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/BlocEvent/10-01-Trend.dart';
import '../../config/app_config.dart';
import '../../data/global.dart';
import '../../model/trend.dart';
import '../../styles/plating_theme.dart';
import '../../widget/GRAPH/ComTrendChart.dart';
import '../../widget/function/export_trend.dart';
import 'TrendPopup.dart';
import 'Trendvar.dart';

/// Graph of the values MES records over time for one line (temperature, current, voltage).
class TrendPage extends StatelessWidget {
  const TrendPage({Key? key, required this.spec, required this.title, required this.pageNumber})
      : super(key: key);

  final MesLineSpec spec;
  final String title;
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    // keyed by line: every line uses this same page, and without the key Flutter would keep the
    // previous line's bloc and state when the menu switches line on the same kind of page
    return BlocProvider(
      key: ValueKey(spec.line),
      create: (_) => Trend_Bloc(spec),
      child: BlocBuilder<Trend_Bloc, TrendState>(
        builder: (context, state) {
          return TrendBody(
              state: state, title: title, pageNumber: pageNumber, line: spec);
        },
      ),
    );
  }
}

class TrendBody extends StatefulWidget {
  const TrendBody({
    Key? key,
    required this.state,
    required this.title,
    required this.pageNumber,
    required this.line,
  }) : super(key: key);

  final TrendState state;
  final MesLineSpec line;
  final String title;
  final int pageNumber;

  @override
  State<TrendBody> createState() => _TrendBodyState();
}

class _TrendBodyState extends State<TrendBody> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    context.read<Trend_Bloc>().add(Trend_Load());
    _refreshTimer = Timer.periodic(TrendVAR.autoRefreshEvery, (_) {
      if (!mounted) return;
      if (widget.state.rangeHours > TrendVAR.autoRefreshMaxHours) return;
      context.read<Trend_Bloc>().add(Trend_Refresh());
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Pagememory = widget.pageNumber;
    final state = widget.state;
    final logs = state.shownLogs;

    return Container(
      color: PlatingColors.floor,
      width: double.infinity,
      height: double.infinity,
      child: LayoutBuilder(
        builder: (context, box) {
          const padding = EdgeInsets.fromLTRB(28, 22, 28, 28);
          const gap = TrendVAR.chartGap;
          final width = box.maxWidth - padding.horizontal;
          final columns =
              math.max(1, ((width + gap) / (TrendVAR.chartMinWidth + gap)).floor());
          final chartWidth = ((width - gap * (columns - 1)) / columns).floorToDouble();

          return SingleChildScrollView(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TrendHeader(title: widget.title, state: state),
                const SizedBox(height: 14),
                if (logs.isEmpty)
                  _NoLogNotice(state: state)
                else ...[
                  _Choices(state: state),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (int index = 0; index < logs.length; index++)
                        SizedBox(
                          width: chartWidth,
                          height: TrendVAR.chartHeight,
                          child: _ChannelPanel(
                            line: widget.line,
                            log: logs[index],
                            data: state.dataByLog[logs[index].id],
                            color: PlatingColors.seriesColor(index, logs.length),
                            loading: state.loading,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TrendHeader extends StatelessWidget {
  const _TrendHeader({required this.title, required this.state});
  final String title;
  final TrendState state;

  @override
  Widget build(BuildContext context) {
    final String status;
    if (!state.loaded || state.loading && state.dataByLog.isEmpty) {
      status = 'Reading from MES';
    } else if (!state.online) {
      status = state.dataByLog.isEmpty
          ? 'No reply from MES'
          : 'No reply from MES. Showing the last values that were read';
    } else if (state.rangeHours > TrendVAR.autoRefreshMaxHours) {
      status = 'Read at ${DateFormat('HH:mm:ss').format(DateTime.now())}';
    } else {
      status = 'Live, updates every ${TrendVAR.autoRefreshEvery.inSeconds} s';
    }
    final statusColor = state.online ? PlatingColors.live : PlatingColors.alarm;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 20,
      runSpacing: 6,
      children: [
        Text(title, style: PlatingText.pageTitle),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Text(status, style: PlatingText.body.copyWith(color: statusColor)),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoLogNotice extends StatelessWidget {
  const _NoLogNotice({required this.state});
  final TrendState state;

  @override
  Widget build(BuildContext context) {
    final String text;
    if (!state.loaded) {
      text = 'Reading from MES.';
    } else if (!state.online) {
      text = 'MES did not answer. Check that KPE MES is running on the PC that records this line, then open this page again.';
    } else {
      text = 'MES does not record temperature, current or voltage over time for this line yet.';
    }
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 26),
        child: Text(text, style: PlatingText.body.copyWith(fontSize: 15)),
      ),
    );
  }
}

/// Which value group and which time range to draw.
class _Choices extends StatelessWidget {
  const _Choices({required this.state});
  final TrendState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<Trend_Bloc>();
    return Wrap(
      spacing: 26,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final kind in state.kinds)
              _ChoicePill(
                label: TrendVAR.titleOf(kind),
                selected: kind == state.selectedKind,
                onTap: () => bloc.add(Trend_SelectKind(kind)),
              ),
          ],
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final range in TrendVAR.ranges.entries)
              _ChoicePill(
                label: range.key,
                selected: range.value == state.rangeHours,
                onTap: () => bloc.add(Trend_SelectRange(range.value)),
              ),
            _ChoicePill(
              label: 'Read again',
              selected: false,
              onTap: () => bloc.add(Trend_Refresh()),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              color: selected ? Colors.white : PlatingColors.ink,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// One channel: its name, the latest value, and the line over the chosen range.
/// A click on the chart opens it large; the two buttons save it as a picture or a CSV file.
class _ChannelPanel extends StatefulWidget {
  const _ChannelPanel({
    required this.line,
    required this.log,
    required this.data,
    required this.color,
    required this.loading,
  });
  final MesLineSpec line;
  final TrendLog log;
  final TrendData? data;
  final Color color;
  final bool loading;

  @override
  State<_ChannelPanel> createState() => _ChannelPanelState();
}

class _ChannelPanelState extends State<_ChannelPanel> {
  final GlobalKey _pictureKey = GlobalKey();
  bool _hover = false;

  String get _tag => widget.log.series.first.tag;

  List<TrendPoint> get _points => widget.data?.pointsByTag[_tag] ?? const <TrendPoint>[];

  String get _fileStem {
    final data = widget.data;
    final stamp = DateFormat('yyyyMMdd-HHmm');
    final range = data == null
        ? stamp.format(DateTime.now())
        : '${stamp.format(DateTime.fromMillisecondsSinceEpoch(data.fromMs))}_'
            '${stamp.format(DateTime.fromMillisecondsSinceEpoch(data.toMs))}';
    return '${fileNamePart(widget.line.line)}_${fileNamePart(widget.log.title)}_$range';
  }

  void _openPopup() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = widget.data;
    showTrendPopup(
      context,
      line: widget.line,
      log: widget.log,
      color: widget.color,
      fromMs: data?.fromMs ?? now - 8 * 3600 * 1000,
      toMs: data?.toMs ?? now,
    );
  }

  @override
  Widget build(BuildContext context) {
    final points = _points;
    final latest = points.isEmpty ? null : points.last.value;
    final unit = TrendVAR.unitOf(widget.log.kind);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: PlatingColors.panel,
          border: Border.all(color: _hover ? widget.color : PlatingColors.line),
          borderRadius: BorderRadius.circular(5),
          boxShadow: _hover
              ? const [BoxShadow(color: Color(0x1A10233F), blurRadius: 10, offset: Offset(0, 3))]
              : const [],
        ),
        child: RepaintBoundary(
          key: _pictureKey,
          child: Container(
            color: PlatingColors.panel,
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(width: 4, height: 16, color: widget.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.log.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlatingText.body.copyWith(
                            color: PlatingColors.ink, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (latest != null)
                      Text('${formatTrendValue(latest)} $unit',
                          style: PlatingText.value.copyWith(fontSize: 16)),
                    const SizedBox(width: 6),
                    _SmallIconButton(
                      icon: Icons.image_outlined,
                      tooltip: 'Save as picture (PNG)',
                      onTap: () => downloadPng(_pictureKey, '$_fileStem.png'),
                    ),
                    _SmallIconButton(
                      icon: Icons.table_rows_outlined,
                      tooltip: 'Save values (CSV)',
                      onTap: points.isEmpty || widget.data == null
                          ? null
                          : () => downloadTrendCsv(
                                fileName: '$_fileStem.csv',
                                label: widget.log.title,
                                unit: unit,
                                points: points,
                                fromMs: widget.data!.fromMs,
                                toMs: widget.data!.toMs,
                              ),
                    ),
                    _SmallIconButton(
                      icon: Icons.open_in_full_rounded,
                      tooltip: 'Open large',
                      onTap: _openPopup,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openPopup,
                      child: _chart(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chart() {
    final data = widget.data;
    if (data == null) {
      return Center(
        child: Text(widget.loading ? 'Reading values.' : 'No reply from MES.',
            style: PlatingText.body),
      );
    }
    return ComTrendChart(
      points: _points,
      fromMs: data.fromMs,
      toMs: data.toMs,
      color: widget.color,
      zeroBased: TrendVAR.zeroBasedKinds.contains(widget.log.kind),
      unit: TrendVAR.unitOf(widget.log.kind),
    );
  }
}

class _SmallIconButton extends StatelessWidget {
  const _SmallIconButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      color: PlatingColors.inkSoft,
      disabledColor: PlatingColors.line,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
    );
  }
}
