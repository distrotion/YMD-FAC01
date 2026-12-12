import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/BlocEvent/09-01-LineMonitor.dart';
import '../../config/app_config.dart';
import '../../data/global.dart';
import '../../data/mes_repository.dart';
import '../../model/line_monitor.dart';
import '../../styles/plating_theme.dart';
import '../../widget/common/ComLineLinkChip.dart';
import 'LineMonitorvar.dart';

/// Live view of one line: every stage as a tank in process order, the bar in each tank, and the
/// lifting robots on the rail above. [tv] is the full-screen view for a wall screen.
class LineMonitorPage extends StatelessWidget {
  const LineMonitorPage({
    Key? key,
    required this.spec,
    required this.title,
    this.pageNumber = 0,
    this.tv = false,
  }) : super(key: key);

  final MesLineSpec spec;
  final String title;
  final int pageNumber;
  final bool tv;

  @override
  Widget build(BuildContext context) {
    // keyed by line: every line uses this same page, and without the key Flutter would keep the
    // previous line's bloc and state when the menu switches line on the same kind of page
    return BlocProvider(
      key: ValueKey(spec.line),
      create: (_) => LineMonitor_Bloc(spec),
      child: BlocBuilder<LineMonitor_Bloc, LineMonitorState>(
        builder: (context, state) {
          return LineMonitorBody(
              state: state, spec: spec, title: title, pageNumber: pageNumber, tv: tv);
        },
      ),
    );
  }
}

/// Opened in its own browser tab with `?tv=<LINE>`: no menu, no sign-in, nothing to click.
class LineMonitorTvScreen extends StatelessWidget {
  const LineMonitorTvScreen({Key? key, required this.line}) : super(key: key);
  final String line;

  @override
  Widget build(BuildContext context) {
    final spec = MesLines.byLine(line);
    return Scaffold(
      backgroundColor: PlatingColors.floor,
      body: spec == null
          ? Center(
              child: Text(
                  'No line "$line". Use ?tv= with one of: ${MesLines.all.map((s) => s.line).join(', ')}',
                  style: PlatingText.body))
          : LineMonitorPage(spec: spec, title: spec.label, tv: true),
    );
  }
}

class LineMonitorBody extends StatefulWidget {
  const LineMonitorBody({
    Key? key,
    required this.state,
    required this.spec,
    required this.title,
    required this.pageNumber,
    required this.tv,
  }) : super(key: key);

  final LineMonitorState state;
  final MesLineSpec spec;
  final String title;
  final int pageNumber;
  final bool tv;

  @override
  State<LineMonitorBody> createState() => _LineMonitorBodyState();
}

class _LineMonitorBodyState extends State<LineMonitorBody> {
  Timer? _pollTimer;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    context.read<LineMonitor_Bloc>().add(LineMonitor_Refresh());
    _pollTimer = Timer.periodic(LineMonitorVAR.pollEvery, (_) {
      if (!mounted) return;
      context.read<LineMonitor_Bloc>().add(LineMonitor_Refresh());
    });
    // Dwell timers count every second between two reads of the line.
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  void _openTv() {
    html.window.open('${Uri.base.origin}/?tv=${widget.spec.line}', '_blank');
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.tv) Pagememory = widget.pageNumber;
    final snapshot = widget.state.snapshot;

    return Container(
      color: PlatingColors.floor,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MonitorHeader(
            spec: widget.spec,
            title: widget.tv ? widget.title : '${widget.title} line monitor',
            state: widget.state,
            now: _now,
            tv: widget.tv,
            onOpenTv: widget.tv ? null : _openTv,
          ),
          const SizedBox(height: 14),
          if (snapshot == null)
            _EmptyNotice(loaded: widget.state.loaded)
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _Figures(snapshot: snapshot, dwellOf: (stage) => _dwellOf(stage, snapshot)),
                const SizedBox(width: 24),
                Expanded(child: _BathLegend(stages: snapshot.stages)),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => _LineStrip(
                  snapshot: snapshot,
                  dwellOf: (stage) => _dwellOf(stage, snapshot),
                  width: box.maxWidth,
                  height: box.maxHeight,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Time the jig has been in the stage.
  ///
  /// The PLC timer is preferred: it does not depend on the clock of the PC showing this page.
  Duration? _dwellOf(MonitorStage stage, LineMonitorSnapshot snapshot) {
    if (!stage.occupied) return null;
    final sinceRead = _now.difference(snapshot.fetchedAt).inSeconds.clamp(0, 3600);
    final plcSeconds = stage.params['time'];
    // A negative timer has wrapped, so it says nothing about how long the bar has been in.
    if (plcSeconds != null && plcSeconds < 0) return null;
    if (plcSeconds != null) return Duration(seconds: plcSeconds.round() + sinceRead);
    final arriveMs = stage.arriveMs;
    if (arriveMs == null) return null;
    final seconds = (_now.millisecondsSinceEpoch - arriveMs) ~/ 1000;
    return Duration(seconds: seconds < 0 ? 0 : seconds);
  }
}

class _MonitorHeader extends StatelessWidget {
  const _MonitorHeader({
    required this.spec,
    required this.title,
    required this.state,
    required this.now,
    required this.tv,
    required this.onOpenTv,
  });
  final MesLineSpec spec;
  final String title;
  final LineMonitorState state;
  final DateTime now;
  final bool tv;
  final VoidCallback? onOpenTv;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final readAt = snapshot == null ? '' : DateFormat('HH:mm:ss').format(snapshot.fetchedAt);
    final String status;
    if (!state.loaded) {
      status = 'Reading the line';
    } else if (state.online) {
      status = 'Live, read at $readAt';
    } else if (snapshot == null) {
      status = 'No reply from MES';
    } else {
      status = 'No reply from MES. Showing the line as it was at $readAt';
    }
    final statusColor = state.online ? PlatingColors.live : PlatingColors.alarm;

    return Row(
      children: [
        Text(title, style: PlatingText.pageTitle.copyWith(fontSize: tv ? 34 : 24)),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Text(status,
                  style: PlatingText.body.copyWith(
                      color: statusColor, fontWeight: FontWeight.w600, fontSize: tv ? 15 : 13)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ComLineLinkChip(spec: spec, large: tv),
        const Spacer(),
        if (tv)
          Text(DateFormat('HH:mm:ss').format(now),
              style: PlatingText.value.copyWith(fontSize: 40)),
        if (onOpenTv != null)
          OutlinedButton.icon(
            onPressed: onOpenTv,
            icon: const Icon(Icons.tv_rounded, size: 18),
            label: const Text('Open TV view'),
            style: OutlinedButton.styleFrom(
              foregroundColor: PlatingColors.ink,
              backgroundColor: PlatingColors.panel,
              side: const BorderSide(color: PlatingColors.line),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
      ],
    );
  }
}

/// The numbers a supervisor looks for first.
class _Figures extends StatelessWidget {
  const _Figures({required this.snapshot, required this.dwellOf});
  final LineMonitorSnapshot snapshot;
  final Duration? Function(MonitorStage stage) dwellOf;

  @override
  Widget build(BuildContext context) {
    MonitorStage? longest;
    var longestDwell = Duration.zero;
    for (final stage in snapshot.stages) {
      final dwell = dwellOf(stage);
      if (dwell != null && dwell > longestDwell) {
        longest = stage;
        longestDwell = dwell;
      }
    }
    final robotsRead = snapshot.robots.where((robot) => robot != null).length;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Figure(value: '${snapshot.jigCount}', label: 'bars on the line'),
        const SizedBox(width: 10),
        _Figure(
          value: longest == null ? '-' : _clock(longestDwell),
          label: longest == null ? 'longest in a tank' : 'longest, in ${longest.position} ${longest.name}',
        ),
        if (snapshot.robots.isNotEmpty) ...[
          const SizedBox(width: 10),
          _Figure(value: '$robotsRead/${snapshot.robots.length}', label: 'robots reporting'),
        ],
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 7, 16, 8),
      decoration: BoxDecoration(
        color: PlatingColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PlatingColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(value, style: PlatingText.value.copyWith(fontSize: 21)),
          const SizedBox(width: 9),
          Text(label, style: PlatingText.body),
        ],
      ),
    );
  }
}

class _EmptyNotice extends StatelessWidget {
  const _EmptyNotice({required this.loaded});
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Text(
        loaded
            ? 'MES did not answer. Check that KPE MES is running on the PC that records this line; this page retries by itself.'
            : 'Reading the line from MES.',
        style: PlatingText.body.copyWith(fontSize: 15),
      ),
    );
  }
}

/// Colour key, limited to the bath kinds this line really has.
class _BathLegend extends StatelessWidget {
  const _BathLegend({required this.stages});
  final List<MonitorStage> stages;

  @override
  Widget build(BuildContext context) {
    final present = <BathKind>{for (final stage in stages) Bath.kindOf(stage.name)};
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final kind in BathKind.values)
          if (present.contains(kind))
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Bath.colorOf[kind]!.withOpacity(0.35),
                    border: Border.all(color: Bath.colorOf[kind]!, width: 1.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(Bath.labelOf[kind]!, style: PlatingText.body.copyWith(fontSize: 12)),
              ],
            ),
      ],
    );
  }
}

/// The whole line in one row, in process order, with the lifting robots on a rail above it.
/// Every stage gets an equal share of the width, so the line always fits the screen.
class _LineStrip extends StatelessWidget {
  const _LineStrip(
      {required this.snapshot, required this.dwellOf, required this.width, required this.height});
  final LineMonitorSnapshot snapshot;
  final Duration? Function(MonitorStage stage) dwellOf;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final stages = snapshot.stages;
    final fitted = width / stages.length;
    final narrow = fitted < LineMonitorVAR.minSlotWidth;
    final slot = narrow ? LineMonitorVAR.minSlotWidth : fitted;
    final railHeight = snapshot.robots.isEmpty ? 0.0 : LineMonitorVAR.railHeight;
    final tankHeight = (height - railHeight)
        .clamp(LineMonitorVAR.minTankHeight, LineMonitorVAR.maxTankHeight)
        .toDouble();

    final strip = SizedBox(
      width: slot * stages.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (railHeight > 0) _RobotRail(stages: stages, robots: snapshot.robots, slot: slot),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final stage in stages)
                _Tank(
                  stage: stage,
                  fields: snapshot.fields,
                  dwell: dwellOf(stage),
                  width: slot,
                  height: tankHeight,
                ),
            ],
          ),
        ],
      ),
    );
    // Only a phone-sized screen is too narrow for the whole line; there it scrolls sideways.
    final scrollsDown = height < railHeight + tankHeight;
    Widget view = strip;
    if (narrow) view = SingleChildScrollView(scrollDirection: Axis.horizontal, child: view);
    if (scrollsDown) view = SingleChildScrollView(child: view);
    return view;
  }
}

/// The overhead rail: a steel beam with one trolley per robot, parked above the stage the PLC
/// says it is at. Trolleys slide when they move.
class _RobotRail extends StatelessWidget {
  const _RobotRail({required this.stages, required this.robots, required this.slot});
  final List<MonitorStage> stages;
  final List<int?> robots;
  final double slot;

  @override
  Widget build(BuildContext context) {
    final indexOf = {for (var i = 0; i < stages.length; i++) stages[i].position: i};
    final trolleyWidth = (slot * 0.92).clamp(24.0, 56.0).toDouble();

    return SizedBox(
      height: LineMonitorVAR.railHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 10,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: PlatingColors.ink,
                borderRadius: BorderRadius.circular(2),
                border: const Border(top: BorderSide(color: Color(0xFF3A4C66), width: 2)),
              ),
            ),
          ),
          for (var robot = 0; robot < robots.length; robot++)
            if (robots[robot] != null && indexOf.containsKey(robots[robot]))
              AnimatedPositioned(
                key: ValueKey('robot$robot'),
                duration: LineMonitorVAR.robotGlide,
                curve: Curves.easeInOut,
                top: 0,
                left: indexOf[robots[robot]]! * slot + (slot - trolleyWidth) / 2,
                width: trolleyWidth,
                child: _Trolley(number: robot + 1),
              ),
        ],
      ),
    );
  }
}

class _Trolley extends StatelessWidget {
  const _Trolley({required this.number});
  final int number;

  static const Color _edge = Color(0xFFB98B00);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: PlatingColors.robot,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: _edge),
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 2)),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text('R$number', style: PlatingText.robot.copyWith(fontSize: 13)),
            ),
          ),
        ),
        // the hoist cable, down to the tank
        Container(width: 2, height: LineMonitorVAR.railHeight - 28, color: _edge),
      ],
    );
  }
}

/// Time in a tank as the operators read it: "45s" under a minute, "37:09" above.
String _clock(Duration dwell) {
  final seconds = dwell.inSeconds;
  if (seconds < 60) return '${seconds}s';
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// One stage as an upright tank: the liquid in its bath colour, the bar hanging in it with its
/// number and time, and the stage name up the side.
class _Tank extends StatelessWidget {
  const _Tank({
    required this.stage,
    required this.fields,
    required this.dwell,
    required this.width,
    required this.height,
  });
  final MonitorStage stage;
  final List<MonitorField> fields;
  final Duration? dwell;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bathColor = Bath.colorOf[Bath.kindOf(stage.name)]!;
    final occupied = stage.occupied;
    final numberSize = (width * 0.30).clamp(10.0, 16.0).toDouble();
    final jigSize = (width * 0.40).clamp(11.0, 26.0).toDouble();
    final smallSize = (width * 0.25).clamp(8.5, 13.0).toDouble();
    final nameSize = (width * 0.30).clamp(9.5, 15.0).toDouble();
    final gap = width > 40 ? 1.5 : 1.0;
    final numberBand = numberSize + 8;
    final edge = occupied ? bathColor : PlatingColors.line;

    return SizedBox(
      width: width,
      height: height,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: numberBand,
              child: Center(
                child: Text('${stage.position}',
                    style: PlatingText.value.copyWith(
                        fontSize: numberSize,
                        color: occupied ? PlatingColors.ink : PlatingColors.inkSoft)),
              ),
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: PlatingColors.panel,
                  border: Border(
                    top: const BorderSide(color: PlatingColors.ink, width: 3),
                    left: BorderSide(color: edge),
                    right: BorderSide(color: edge),
                    bottom: BorderSide(color: edge, width: 2),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    // the liquid
                    Positioned.fill(
                      top: (height - numberBand) * LineMonitorVAR.liquidTop,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              bathColor.withOpacity(occupied ? 0.20 : 0.10),
                              bathColor.withOpacity(occupied ? 0.38 : 0.22),
                            ],
                          ),
                          border: Border(
                              top: BorderSide(color: bathColor.withOpacity(0.7), width: 1.5)),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (occupied)
                          _BarTag(
                            jig: stage.jig!,
                            dwell: _timerWrapped
                                ? MesRepository.stoppedTimerText
                                : (dwell == null ? null : _clock(dwell!)),
                            stopped: _timerWrapped,
                            values: _values(),
                            edge: bathColor,
                            jigSize: jigSize,
                            smallSize: smallSize,
                            compact: width < 40,
                          ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 8),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: Text(
                                  stage.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PlatingText.stageName.copyWith(
                                      fontSize: nameSize,
                                      fontWeight: occupied ? FontWeight.w700 : FontWeight.w500,
                                      color: PlatingColors.ink.withOpacity(occupied ? 1 : 0.75)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _timerWrapped => (stage.params['time'] ?? 0) < 0;

  /// Every recorded value except the timer, as number and unit: ("120", "A"), ("2.8", "V").
  List<(String, String)> _values() {
    final values = <(String, String)>[];
    for (final field in fields) {
      if (field.key == 'time') continue;
      final value = stage.params[field.key];
      if (value == null) continue;
      values.add((value.toStringAsFixed(field.decimals), field.unit));
    }
    return values;
  }
}

/// The tag of the bar hanging in a tank: its jig number on a dark band, how long it has been
/// in, then what the PLC reads there. It has its own white face so it reads the same above
/// or below the liquid surface.
class _BarTag extends StatelessWidget {
  const _BarTag({
    required this.jig,
    required this.dwell,
    required this.values,
    required this.edge,
    required this.jigSize,
    required this.smallSize,
    required this.compact,
    this.stopped = false,
  });
  final String jig;
  final String? dwell;
  final List<(String, String)> values;
  final Color edge;
  final double jigSize;
  final double smallSize;

  /// A narrow tank: no side margin, and "°C" shortened to "°" so the numbers stay readable.
  final bool compact;

  /// The timer has wrapped: [dwell] is a word, shown softer than a time.
  final bool stopped;

  @override
  Widget build(BuildContext context) {
    final side = compact ? 0.0 : 2.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the hanger from the rim
        Center(child: Container(width: 2, height: 5, color: PlatingColors.ink)),
        Container(
          margin: EdgeInsets.symmetric(horizontal: side),
          decoration: BoxDecoration(
            color: PlatingColors.panel,
            borderRadius: BorderRadius.circular(compact ? 3 : 4),
            border: Border.all(color: edge, width: compact ? 1 : 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x2610233F), blurRadius: 4, offset: Offset(0, 1.5)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: PlatingColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(jig,
                      style: PlatingText.jig.copyWith(fontSize: jigSize, color: Colors.white)),
                ),
              ),
              if (dwell != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(side / 2, 3, side / 2, 1),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(dwell!,
                        style: PlatingText.value.copyWith(
                            fontSize: stopped ? smallSize : smallSize + 1.5,
                            fontWeight: stopped ? FontWeight.w600 : FontWeight.w800,
                            fontStyle: stopped ? FontStyle.italic : FontStyle.normal,
                            color: stopped ? PlatingColors.inkSoft : PlatingColors.ink)),
                  ),
                ),
              if (values.isNotEmpty) ...[
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                  color: edge.withOpacity(0.35),
                ),
                for (final (number, unit) in values)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: side / 2, vertical: 0.5),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(TextSpan(children: [
                        TextSpan(
                            text: number,
                            style: PlatingText.value.copyWith(
                                fontSize: smallSize,
                                fontWeight: FontWeight.w700,
                                color: PlatingColors.ink)),
                        TextSpan(
                            text: compact && unit == '°C' ? '°' : unit,
                            style: PlatingText.value.copyWith(
                                fontSize: smallSize - 1.5,
                                fontWeight: FontWeight.w600,
                                color: PlatingColors.inkSoft)),
                      ])),
                    ),
                  ),
              ],
              const SizedBox(height: 3),
            ],
          ),
        ),
      ],
    );
  }
}
