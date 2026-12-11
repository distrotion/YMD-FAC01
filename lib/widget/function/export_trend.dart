import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../model/trend.dart';
import 'download_csv.dart';

/// Saves what is drawn inside the [RepaintBoundary] with [boundaryKey] as a PNG file.
/// Returns false when the picture could not be taken (the widget is not on screen).
Future<bool> downloadPng(GlobalKey boundaryKey, String fileName) async {
  final boundary = boundaryKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return false;
  // Twice the screen size, so the picture stays sharp in a document or a slide.
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) return false;
  downloadBytes(fileName, bytes.buffer.asUint8List(), 'image/png');
  return true;
}

/// Saves the values of one channel between [fromMs] and [toMs] as a CSV file: one row per
/// recorded value, with the time as the PC shows it.
void downloadTrendCsv({
  required String fileName,
  required String label,
  required String unit,
  required List<TrendPoint> points,
  required int fromMs,
  required int toMs,
}) {
  final timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
  final header = unit.isEmpty ? label : '$label ($unit)';
  final rows = StringBuffer('Time,${_csvCell(header)}\r\n');
  for (final point in points) {
    if (point.ms < fromMs || point.ms > toMs) continue;
    rows.write('${timeFormat.format(DateTime.fromMillisecondsSinceEpoch(point.ms))},${point.value}\r\n');
  }
  downloadCsv(fileName, rows.toString());
}

/// A file name part made of letters, digits and dashes: "30 Bright Nickel 2" -> "30-Bright-Nickel-2".
String fileNamePart(String text) =>
    text.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

String _csvCell(String text) =>
    text.contains(RegExp(r'[",\r\n]')) ? '"${text.replaceAll('"', '""')}"' : text;
