import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../model/trend.dart';
import '../../styles/plating_theme.dart';

/// Line chart of one recorded channel between [fromMs] and [toMs].
///
/// The small charts on the graph page are drawn with [interactive] off (a click opens the
/// popup); the popup turns it on: pointing at the line shows a crosshair with time and value.
class ComTrendChart extends StatelessWidget {
  const ComTrendChart({
    Key? key,
    required this.points,
    required this.fromMs,
    required this.toMs,
    required this.color,
    this.zeroBased = false,
    this.unit = '',
    this.interactive = false,
  }) : super(key: key);

  final List<TrendPoint> points;
  final int fromMs;
  final int toMs;
  final Color color;

  /// Axis starts at 0 (current, voltage, speed): 0 must look like "off".
  final bool zeroBased;
  final String unit;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(child: Text('Nothing was recorded in this time range.', style: PlatingText.body));
    }

    final spanSeconds = math.max(1, (toMs - fromMs) ~/ 1000);
    // A pause in recording (MES stopped, PLC offline) is left open, not bridged by a line.
    final gapSeconds = math.max(180, spanSeconds ~/ 60);
    final spots = <FlSpot>[];
    var minValue = double.infinity;
    var maxValue = double.negativeInfinity;
    int? previousMs;
    for (final point in points) {
      if (point.ms < fromMs || point.ms > toMs) continue;
      if (previousMs != null && (point.ms - previousMs) ~/ 1000 > gapSeconds) {
        spots.add(FlSpot.nullSpot);
      }
      spots.add(FlSpot((point.ms - fromMs) / 1000, point.value));
      minValue = math.min(minValue, point.value);
      maxValue = math.max(maxValue, point.value);
      previousMs = point.ms;
    }
    if (minValue == double.infinity) {
      return Center(child: Text('Nothing was recorded in this time range.', style: PlatingText.body));
    }

    final padding = math.max(1.0, (maxValue - minValue) * 0.1);
    final fromZero = zeroBased && minValue >= 0;
    final axisText = PlatingText.body.copyWith(fontSize: interactive ? 12 : 10);
    final axisFormat = spanSeconds > 36 * 3600 ? DateFormat('d MMM HH:mm') : DateFormat('HH:mm');
    final tipFormat = DateFormat('d MMM yyyy  HH:mm:ss');
    DateTime timeAt(double seconds) =>
        DateTime.fromMillisecondsSinceEpoch(fromMs + (seconds * 1000).round());
    final xTicks = interactive ? 6 : 4;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: spanSeconds.toDouble(),
        minY: fromZero ? 0 : minValue - padding,
        maxY: fromZero ? math.max(1.0, maxValue * 1.1) : maxValue + padding,
        clipData: const FlClipData.all(),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: color,
            barWidth: interactive ? 2 : 1.6,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: color.withOpacity(0.08)),
          ),
        ],
        gridData: FlGridData(
          verticalInterval: spanSeconds / xTicks,
          getDrawingHorizontalLine: (_) => const FlLine(color: PlatingColors.floor, strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: PlatingColors.floor, strokeWidth: 1),
        ),
        borderData: FlBorderData(
          show: true,
          border: const Border(bottom: BorderSide(color: PlatingColors.line)),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: interactive ? 48 : 40,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) return const SizedBox.shrink();
                return SideTitleWidget(meta: meta, child: Text(meta.formattedValue, style: axisText));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: interactive ? 26 : 22,
              interval: spanSeconds / xTicks,
              getTitlesWidget: (value, meta) {
                if (value == meta.max) return const SizedBox.shrink();
                return SideTitleWidget(
                    meta: meta, child: Text(axisFormat.format(timeAt(value)), style: axisText));
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: interactive,
          getTouchedSpotIndicator: (bar, indexes) => [
            for (final _ in indexes)
              TouchedSpotIndicatorData(
                const FlLine(color: PlatingColors.ink, strokeWidth: 1, dashArray: [4, 4]),
                FlDotData(
                  getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                      radius: 4, color: color, strokeWidth: 2, strokeColor: Colors.white),
                ),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => PlatingColors.ink,
            getTooltipItems: (touched) => [
              for (final spot in touched)
                LineTooltipItem(
                  '${tipFormat.format(timeAt(spot.x))}\n',
                  const TextStyle(
                      fontFamily: PlatingText.family, fontSize: 12, color: Color(0xFFC5CED9)),
                  children: [
                    TextSpan(
                      text: '${formatTrendValue(spot.y)} $unit',
                      style: const TextStyle(
                          fontFamily: PlatingText.family,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      duration: Duration.zero,
    );
  }
}

String formatTrendValue(double value) =>
    value == value.roundToDouble() ? value.round().toString() : value.toStringAsFixed(1);
