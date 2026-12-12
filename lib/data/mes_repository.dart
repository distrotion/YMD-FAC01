import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../model/day_report.dart';
import '../model/line_link.dart';
import '../model/line_monitor.dart';
import 'bar_order.dart';
import 'ghost_bar_filter.dart';
import '../model/stage_table.dart';
import '../model/trend.dart';

/// Same two members the pages used from the old Dio response, so call sites barely change.
class MesResponse {
  const MesResponse(this.statusCode, this.data, {this.signature = ''});
  final int statusCode;
  final List<Map<String, dynamic>> data;

  /// Same text for the same rows; lets a page skip a rebuild when nothing changed.
  final String signature;
}

class PartCsvRow {
  const PartCsvRow(this.itemId, this.values);
  final String itemId;

  /// `PartName` and/or `QTY`; only cells that were filled in.
  final Map<String, String> values;
}

class PartCsv {
  const PartCsv({this.rows = const [], this.message = ''});
  final List<PartCsvRow> rows;

  /// Why nothing can be saved; empty when [rows] has work.
  final String message;
}

class CsvUploadResult {
  const CsvUploadResult({required this.updated, required this.failed, this.message = ''});
  final int updated;
  final int failed;
  final String message;
}

/// Reads KPE MES Line Recorder data and reshapes it into the wide row of the first recorder:
/// one row per jig with `ItemID, ItemNO, PartNumber, PartName, QTY, LoadingTime` and
/// `State<NN>timePV / tempPV / voltPV / amPV / rpmPV` per stage.
class MesRepository {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 20),
  ));

  /// MES value key -> column suffix of the old wide row.
  static const Map<String, String> _columnOfParam = {
    'time': 'timePV',
    'temp': 'tempPV',
    'volt': 'voltPV',
    'amp': 'amPV',
    'rpm': 'rpmPV',
  };

  /// `<line>|<ItemID>` shown in a table -> MES job key, filled by every fetch.
  static final Map<String, String> _jobKeyOfItemId = {};

  /// PLC Part No of one table row, or null while MES has not looked it up yet.
  static String? plcPartNo(Map<String, dynamic> row) => _text(row['PlcPartNo']);

  /// PLC Part Name of one table row, or null while MES has not looked it up yet.
  static String? plcPartName(Map<String, dynamic> row) => _text(row['PlcPartName']);

  /// Jobs of one day, newest first. [date] is `YYYY-MM-DD`; null means today.
  /// Never throws: a failed request returns status 0 with no rows.
  static Future<MesResponse> fetchWideRows(MesLineSpec spec, {String? date}) async {
    try {
      final jobs = (await _fetchJobs(spec, _dateKey(date))).reversed;
      final rows = jobs.map((job) => _toWideRow(job, spec)).toList();
      return MesResponse(200, rows, signature: jsonEncode(rows));
    } catch (_) {
      return const MesResponse(0, []);
    }
  }

  /// Stores a hand-typed value (PartName, QTY) on one job. Returns false when MES did not save it.
  static Future<bool> setJobValue(
      MesLineSpec spec, String itemId, String key, String value) async {
    try {
      final jobKey = await _resolveJobKey(spec, itemId);
      if (jobKey == null) return false;
      final response = await _dio.post(
        '${spec.mesUrl}/api/line-recorder/lines/${spec.line}/comment',
        data: {'jobKey': jobKey, 'key': key, 'value': value},
      );
      final body = response.data;
      return body is Map && body['ok'] == true && body['updated'] == true;
    } catch (_) {
      return false;
    }
  }

  /// CSV with the columns `Item, PartName, QTY` (the exported report, filled in by hand).
  /// A cell that is empty or `-` (how the export writes "no value") is skipped, so a
  /// half-filled sheet never erases names already saved in MES.
  static Future<CsvUploadResult> uploadPartCsv(MesLineSpec spec, String rawCsv) async {
    final parsed = parsePartCsv(rawCsv);
    if (parsed.message.isNotEmpty) {
      return CsvUploadResult(updated: 0, failed: 0, message: parsed.message);
    }
    int updated = 0;
    int failed = 0;
    for (final row in parsed.rows) {
      bool rowOk = true;
      for (final entry in row.values.entries) {
        rowOk = await setJobValue(spec, row.itemId, entry.key, entry.value) && rowOk;
      }
      rowOk ? updated++ : failed++;
    }
    return CsvUploadResult(updated: updated, failed: failed);
  }

  /// The rows of a `Item, PartName, QTY` CSV that have something to save.
  static PartCsv parsePartCsv(String rawCsv) {
    final text = rawCsv.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final firstLine = text.split('\n').first;
    final delimiter = !firstLine.contains(',') && firstLine.contains(';') ? ';' : ',';
    final rows = const CsvToListConverter(shouldParseNumbers: false)
        .convert(text, fieldDelimiter: delimiter, eol: '\n')
        .map((row) => row.map((cell) => '$cell'.trim()).toList())
        .where((row) => row.any((cell) => cell.isNotEmpty))
        .toList();
    if (rows.length < 2) return const PartCsv(message: 'CSV has no data rows');
    final headers = rows.first;
    final itemColumn = headers.indexOf('Item');
    final nameColumn = headers.indexOf('PartName');
    final qtyColumn = headers.indexOf('QTY');
    if (itemColumn < 0 || (nameColumn < 0 && qtyColumn < 0)) {
      return const PartCsv(message: 'CSV needs the columns Item, PartName, QTY');
    }
    final filled = <PartCsvRow>[];
    for (final cells in rows.skip(1)) {
      final itemId = _cell(cells, itemColumn);
      if (itemId.isEmpty) continue;
      final values = <String, String>{
        'PartName': _filledCell(cells, nameColumn),
        'QTY': _filledCell(cells, qtyColumn),
      }..removeWhere((_, value) => value.isEmpty);
      if (values.isNotEmpty) filled.add(PartCsvRow(itemId, values));
    }
    if (filled.isEmpty) {
      return const PartCsv(message: 'No Program no. or QTY filled in. Nothing was saved.');
    }
    return PartCsv(rows: filled);
  }

  static String _filledCell(List<String> cells, int index) {
    final value = _cell(cells, index);
    return value == '-' ? '' : value;
  }

  /// Where every jig is right now. Returns null when MES did not answer.
  static Future<LineMonitorSnapshot?> fetchLineMonitor(MesLineSpec spec) async {
    try {
      final layout = await _layoutOf(spec);
      final robotsRead = _robotsOf(spec);
      final response = await _dio.get(
        '${spec.mesUrl}/api/line-recorder/state',
        queryParameters: {'line': spec.line},
      );
      final body = response.data;
      if (body is! Map || body['ok'] != true || body['state'] is! Map) return null;
      final occupancy = (body['state'] as Map)['occ'];
      final byPosition = occupancy is Map ? occupancy : const {};

      final stages = <MonitorStage>[];
      for (final slot in layout.slots) {
        final held = byPosition['${slot.position}'];
        if (held is! Map || held['carrier'] == null) {
          stages.add(MonitorStage(position: slot.position, name: slot.name));
          continue;
        }
        final params = <String, num>{};
        if (held['params'] is Map) {
          (held['params'] as Map).forEach((key, value) {
            final parsed = value is num ? value : num.tryParse('$value');
            if (parsed != null && !parsed.isNaN) params['$key'] = parsed;
          });
        }
        stages.add(MonitorStage(
          position: slot.position,
          name: slot.name,
          jig: '${held['carrier']}',
          arriveMs: int.tryParse('${held['arriveTs'] ?? ''}'),
          params: params,
        ));
      }
      return LineMonitorSnapshot(
          stages: stages,
          fields: layout.fields,
          fetchedAt: DateTime.now(),
          robots: await robotsRead);
    } catch (_) {
      return null;
    }
  }

  /// Stage number of each lifting robot. A failed read gives nulls: the line still shows.
  static Future<List<int?>> _robotsOf(MesLineSpec spec) async {
    final unknown = List<int?>.filled(spec.robotCount, null);
    if (spec.robotCount == 0 || spec.device.isEmpty) return unknown;
    try {
      final response = await _dio.get('${spec.mesUrl}/api/values');
      final device = response.data is Map ? (response.data as Map)[spec.device] : null;
      final tags = device is Map ? device['tags'] : null;
      if (tags is! Map) return unknown;
      return [
        for (var robot = 1; robot <= spec.robotCount; robot++)
          _goodInt(tags['CRANE_POS_$robot']),
      ];
    } catch (_) {
      return unknown;
    }
  }

  /// Whether the line's MES answers and still talks to the line PLC (`<device>.connected` and
  /// the `__online` tag). A failed or slow request means the MES PC itself is out of reach.
  static Future<LineLink> fetchLineLink(MesLineSpec spec) async {
    try {
      final response = await _dio.get('${spec.mesUrl}/api/values',
          options: Options(receiveTimeout: const Duration(seconds: 6)));
      return lineLinkOf(response.data, spec.device);
    } catch (_) {
      return LineLink.mesUnreachable;
    }
  }

  /// PLC status of [device] in an `/api/values` reply. A device MES does not list counts as
  /// offline: MES answered, so the network is fine.
  static LineLink lineLinkOf(Object? values, String device) {
    final entry = values is Map ? values[device] : null;
    if (entry is! Map) return LineLink.plcOffline;
    final tags = entry['tags'];
    final onlineTag = tags is Map ? tags['__online'] : null;
    final onlineValue = onlineTag is Map ? onlineTag['value'] : null;
    final plcAnswers = entry['connected'] == true && '$onlineValue' != '0';
    return plcAnswers ? LineLink.online : LineLink.plcOffline;
  }

  static int? _goodInt(Object? tag) {
    if (tag is! Map || tag['quality'] != 'good') return null;
    final value = tag['value'];
    return value is num ? value.round() : int.tryParse('$value');
  }

  /// Every jig of one day with real values per stage, for the Excel report.
  /// [date] is `YYYY-MM-DD`; null or empty means today. Returns null when MES did not answer.
  static Future<DayReport?> fetchDayReport(MesLineSpec spec, {String? date}) async {
    try {
      final dateKey = _dateKey(date);
      final layout = await _layoutOf(spec);
      final jobs = await _fetchJobs(spec, dateKey);
      return DayReport(
        dateKey: dateKey,
        stages: [for (final slot in layout.slots) ReportStage(slot.position, slot.name)],
        fields: layout.fields,
        jobs: jobs.map(_toReportJob).toList(),
        hasPlcPart: spec.hasPlcPart,
        showProgramNo: spec.showProgramNo,
      );
    } catch (_) {
      return null;
    }
  }

  static ReportJob _toReportJob(Map<String, dynamic> job) {
    final header = job['header'] is Map ? job['header'] as Map : const {};
    final valuesByStage = <int, Map<String, num>>{};
    for (final step in (job['steps'] is List ? job['steps'] as List : const [])) {
      if (step is! Map) continue;
      final station = int.tryParse('${step['station']}');
      if (station == null) continue;
      final values = <String, num>{};
      if (step['params'] is Map) {
        (step['params'] as Map).forEach((key, value) {
          final parsed = value is num ? value : num.tryParse('$value');
          if (parsed != null && !parsed.isNaN && !parsed.isInfinite) values['$key'] = parsed;
        });
      }
      final dwell = step['dwell'];
      if (!values.containsKey('time') && dwell is num) values['time'] = dwell;
      // Same rule as the table: a second pass through a stage replaces the first.
      valuesByStage[station] = values;
    }
    final enterMs = _asInt(job['enter_at']);
    return ReportJob(
      itemId: _itemIdOf(job),
      jig: '${job['carrier'] ?? ''}',
      partNumber: _text(header['PartNumber']) ?? '',
      partName: _text(header['PartName']) ?? '',
      qty: _text(header['QTY']) ?? '',
      plcPartNo: _text(header['PLC_PartNo']) ?? '',
      plcPartName: _text(header['PLC_PartName']) ?? '',
      loadedAt: enterMs > 0 ? DateTime.fromMillisecondsSinceEpoch(enterMs) : null,
      valuesByStage: valuesByStage,
    );
  }

  /// Recorded channels of a line: MES datalogs in the groups `<LINE>-<KIND>`, in name order.
  /// Returns null when MES did not answer.
  static Future<List<TrendLog>?> fetchTrendLogs(MesLineSpec spec) async {
    try {
      final response = await _dio.get('${spec.mesUrl}/api/datalogs');
      final body = response.data;
      if (body is! Map || body['logs'] is! List) return null;
      final prefix = '${spec.line}-';
      final logs = <TrendLog>[];
      for (final log in body['logs'] as List) {
        if (log is! Map || log['enabled'] == false) continue;
        final group = '${log['group'] ?? ''}';
        if (!group.startsWith(prefix) || group.length == prefix.length) continue;
        final series = <TrendSeries>[];
        for (final entry in (log['series'] is List ? log['series'] as List : const [])) {
          if (entry is! Map || entry['text'] == true) continue;
          final tag = '${entry['tag'] ?? ''}';
          if (tag.isEmpty) continue;
          final label = '${entry['label'] ?? ''}'.trim();
          series.add(TrendSeries(tag: tag, label: label.isEmpty ? tag : label));
        }
        if (series.isEmpty) continue;
        logs.add(TrendLog(
          id: '${log['id']}',
          name: '${log['name']}',
          kind: group.substring(prefix.length).toUpperCase(),
          series: series,
        ));
      }
      logs.sort((a, b) => a.name.compareTo(b.name));
      return logs;
    } catch (_) {
      return null;
    }
  }

  /// Recorded values of one group between two times. MES thins a long range down to
  /// min/max per time slot, so peaks stay visible. Returns null when MES did not answer.
  static Future<TrendData?> fetchTrend(
      MesLineSpec spec, String logId, int fromMs, int toMs) async {
    try {
      final response = await _dio.get(
        '${spec.mesUrl}/api/datalogs/$logId/history',
        // MES keeps min and max per slot, so 1500 slots still show every peak on a small chart.
        queryParameters: {'fromMs': fromMs, 'toMs': toMs, 'limit': 1500},
      );
      final body = response.data;
      if (body is! Map || body['ok'] != true || body['rows'] is! List) return null;
      final pointsByTag = <String, List<TrendPoint>>{};
      for (final row in body['rows'] as List) {
        if (row is! Map) continue;
        final value = row['value'];
        final ms = int.tryParse('${row['ts']}');
        if (ms == null || value is! num || value.isNaN || value.isInfinite) continue;
        pointsByTag.putIfAbsent('${row['tag']}', () => []).add(TrendPoint(ms, value.toDouble()));
      }
      for (final points in pointsByTag.values) {
        points.sort((a, b) => a.ms.compareTo(b.ms));
      }
      return TrendData(fromMs: fromMs, toMs: toMs, pointsByTag: pointsByTag);
    } catch (_) {
      return null;
    }
  }

  /// Column order inside one tank, the same order the old tables used.
  static const List<String> _stageValueOrder = ['volt', 'amp', 'temp', 'rpm', 'time'];
  static const Map<String, String> _stageValueLabel = {
    'volt': 'Volt',
    'amp': 'Amp',
    'temp': 'Temp',
    'rpm': 'Rpm',
    'time': 'Time',
  };

  /// The tank columns of a table: every stage after loading, each with only the values MES
  /// records there. Null when MES does not answer.
  static Future<List<StageColumn>?> fetchStageColumns(MesLineSpec spec) async {
    try {
      final layout = await _layoutOf(spec);
      final fieldOf = {for (final field in layout.fields) field.key: field};
      int rank(String key) {
        final index = _stageValueOrder.indexOf(key);
        return index < 0 ? _stageValueOrder.length : index;
      }

      final columns = <StageColumn>[];
      for (final slot in layout.slots) {
        // Station 1 is loading; the tables show its time as the loading time column.
        if (slot.station == '1') continue;
        final keys = slot.params.where((key) => key == 'time' || fieldOf.containsKey(key)).toList()
          ..sort((a, b) => rank(a).compareTo(rank(b)));
        columns.add(StageColumn(
          station: slot.station,
          title: '${slot.station.padLeft(2, '0')} ${slot.name}',
          values: [
            for (final key in keys)
              StageValue(
                key: key,
                label: _stageValueLabel[key] ?? fieldOf[key]?.label ?? key,
                decimals: fieldOf[key]?.decimals ?? 0,
              ),
          ],
        ));
      }
      return columns;
    } catch (_) {
      return null;
    }
  }

  /// Recorded time (s) of one station in a wide row, null when the bar has none.
  static num? stageTime(Map<String, dynamic> row, String station) {
    final stages = row[stageValuesKey];
    final values = stages is Map ? stages[station] : null;
    final raw = values is Map ? values['time'] : null;
    return raw is num ? raw : num.tryParse('${raw ?? ''}');
  }

  /// Shown instead of a negative PLC timer: its 16-bit count wrapped while the line stood still.
  static const String stoppedTimerText = 'stopped';

  /// Text of one tank value in a wide row, "-" when the bar has none.
  static String stageText(Map<String, dynamic> row, String station, StageValue value) {
    final stages = row[stageValuesKey];
    final values = stages is Map ? stages[station] : null;
    final raw = values is Map ? values[value.key] : null;
    final number = raw is num ? raw : num.tryParse('${raw ?? ''}');
    if (value.key == 'time' && number != null && number < 0) return stoppedTimerText;
    // Zero is shown as "-" like the old tables: an idle rectifier or an empty timer.
    if (number == null || number.isNaN || number.isInfinite || number == 0) return '-';
    if (value.key == 'time') return number.round().toString();
    return number.toStringAsFixed(value.decimals);
  }

  /// Key of the per-tank values (as MES recorded them, unscaled) inside a wide row.
  static const String stageValuesKey = 'stageValues';

  static final Map<String, _LineLayout> _layoutCache = {};

  /// Stage names and value fields of a line. Re-read once a minute so a rename in MES shows up.
  static Future<_LineLayout> _layoutOf(MesLineSpec spec) async {
    final line = spec.line;
    final cached = _layoutCache[line];
    if (cached != null && DateTime.now().difference(cached.readAt).inSeconds < 60) {
      return cached;
    }
    final response =
        await _dio.get('${spec.mesUrl}/api/line-recorder/lines/$line/config');
    final body = response.data;
    final config = body is Map && body['config'] is Map ? body['config'] as Map : body as Map;
    final stations = config['stations'] is Map ? config['stations'] as Map : const {};
    final source = config['source'] is Map ? config['source'] as Map : const {};
    final positions = source['positions'] is List ? source['positions'] as List : const [];

    final slots = <_StageSlot>[];
    for (final entry in positions) {
      if (entry is! Map) continue;
      final position = int.tryParse('${entry['pos']}');
      if (position == null) continue;
      final station = stations['${entry['station']}'];
      final rawName = station is Map ? '${station['name'] ?? ''}' : '';
      // Station names are stored as "19 Cu Cyanide Plate 1"; the number is shown separately.
      final name = rawName.replaceFirst(RegExp(r'^\d+\s+'), '');
      final paramTags = entry['paramTags'] is Map ? entry['paramTags'] as Map : const {};
      slots.add(_StageSlot(position, name.isEmpty ? 'Stage $position' : name, '${entry['station']}',
          {'time', ...paramTags.keys.map((key) => '$key')}));
    }
    slots.sort((a, b) => a.position.compareTo(b.position));

    final fields = <MonitorField>[];
    for (final field in (config['fields'] is List ? config['fields'] as List : const [])) {
      if (field is! Map || field['scope'] != 'step') continue;
      fields.add(MonitorField(
        key: '${field['key']}',
        label: '${field['label'] ?? field['key']}',
        unit: '${field['unit'] ?? ''}',
        decimals: int.tryParse('${field['decimals'] ?? 0}') ?? 0,
      ));
    }
    final layout = _LineLayout(slots, fields, DateTime.now());
    _layoutCache[line] = layout;
    return layout;
  }

  // ---------------------------------------------------------------------------------------

  /// Every job of the day, oldest bar first (see bar_order.dart). MES answers a page at a time (200 jobs, newest first), so while a
  /// page comes back full, the next one asks for jobs at or before the oldest time seen.
  static Future<List<Map<String, dynamic>>> _fetchJobs(MesLineSpec spec, String dateKey) async {
    final byKey = <String, Map<String, dynamic>>{};
    int? olderThanMs;
    while (true) {
      final page = await _fetchJobPage(spec, dateKey, olderThanMs);
      int added = 0;
      int? oldestMs;
      for (final job in page) {
        final key = '${job['job_key']}';
        if (byKey.putIfAbsent(key, () => job) == job) added++;
        final ms = _jobTimeMs(job);
        if (ms != null && (oldestMs == null || ms < oldestMs)) oldestMs = ms;
      }
      // Inclusive `to` keeps jobs that share the boundary time; stop once a page adds nothing.
      if (page.length < _mesJobPageSize || added == 0 || oldestMs == null) break;
      olderThanMs = oldestMs;
    }
    for (final job in byKey.values) {
      _jobKeyOfItemId[_jobCacheKey(spec, _itemIdOf(job))] = '${job['job_key']}';
    }
    return sortBarsOldestFirst(withoutGhostBars(byKey.values.toList()));
  }

  /// Page size MES uses when the request sends no limit.
  static const int _mesJobPageSize = 200;

  static Future<List<Map<String, dynamic>>> _fetchJobPage(
      MesLineSpec spec, String dateKey, int? atOrBeforeMs) async {
    final response = await _dio.get(
      '${spec.mesUrl}/api/line-recorder/jobs',
      queryParameters: {
        'line': spec.line,
        'date': dateKey,
        if (atOrBeforeMs != null) 'to': atOrBeforeMs,
      },
    );
    final body = response.data;
    if (body is! Map || body['ok'] != true || body['jobs'] is! List) {
      throw StateError('unexpected MES reply');
    }
    return [
      for (final job in body['jobs'] as List)
        if (job is Map) Map<String, dynamic>.from(job),
    ];
  }

  /// The time MES sorts jobs by: register, else load, else enter, else created.
  static int? _jobTimeMs(Map<String, dynamic> job) {
    for (final key in const ['register_at', 'load_at', 'enter_at', 'created_at']) {
      final ms = int.tryParse('${job[key] ?? ''}');
      if (ms != null) return ms;
    }
    return null;
  }

  static Map<String, dynamic> _toWideRow(Map<String, dynamic> job, MesLineSpec spec) {
    final header = job['header'] is Map ? job['header'] as Map : const {};
    final row = <String, dynamic>{
      'ItemID': _itemIdOf(job),
      'ItemNO': _text(job['carrier']),
      // The report's "Bar no." column shows PartNumber and "Program no." shows PartName.
      'PartNumber': _text(header['PartNumber']) ?? _text(job['carrier']),
      'PartName': _text(header['Program']) ?? _text(header['PartName']),
      'QTY': _text(header['QTY']),
      'LoadingTime': _text(job['enter_at']),
      // left the line: every tank it will pass is recorded
      'Finished': job['exit_at'] != null,
      // MES lost part of this bar's run (a gap while recording, or an old record with stages missing)
      'Incomplete': job['gap'] == true || header['incomplete'] == true,
      // Saved by the MES script that reads E3/E0 of the PLC (read-only) for each bar.
      'PlcPartNo': _text(header['PLC_PartNo']),
      'PlcPartName': _text(header['PLC_PartName']),
    };
    final steps = job['steps'] is List ? job['steps'] as List : const [];
    for (final step in steps) {
      if (step is Map) _applyStep(row, step, spec);
    }
    return row;
  }

  /// Writes one finished stage into the row.
  ///
  /// A jig that passes the same stage twice keeps the values of its LAST pass, because the old
  /// row has one cell per stage. Change this function to keep the first pass or the longest one.
  static void _applyStep(Map<String, dynamic> row, Map step, MesLineSpec spec) {
    final station = int.tryParse('${step['station']}');
    if (station == null || station < 1 || station > 99) return;
    final prefix = 'State${station.toString().padLeft(2, '0')}';
    final params = step['params'] is Map ? step['params'] as Map : const {};

    final stageValues = (row[stageValuesKey] ??= <String, Map<String, dynamic>>{})
        as Map<String, Map<String, dynamic>>;
    stageValues['$station'] = {
      ...params.map((key, value) => MapEntry('$key', value)),
      if (params['time'] == null && step['dwell'] != null) 'time': step['dwell'],
    };

    _columnOfParam.forEach((paramKey, column) {
      dynamic value = params[paramKey];
      // The PLC timer is the dwell the operator knows; the tracked dwell is only the fallback.
      if (paramKey == 'time' && value == null) value = step['dwell'];
      final text = _number(value, spec.rawScale[paramKey] ?? 1);
      if (text != null) row['$prefix$column'] = text;
    });
  }

  static Future<String?> _resolveJobKey(MesLineSpec spec, String itemId) async {
    final known = _jobKeyOfItemId[_jobCacheKey(spec, itemId)];
    if (known != null) return known;
    // ItemID starts with the job's date, so that day can be loaded to find the job.
    final dateKey = itemId.split('-').first;
    if (!RegExp(r'^\d{8}$').hasMatch(dateKey)) return null;
    await _fetchJobs(spec, dateKey);
    return _jobKeyOfItemId[_jobCacheKey(spec, itemId)];
  }

  /// Every line names its items `<yyyymmdd>-<jig>`, so the line is part of the key.
  static String _jobCacheKey(MesLineSpec spec, String itemId) => '${spec.line}|$itemId';

  /// Short id for the Item column: `<yyyymmdd>-<jig>` plus `-<run>` for a repeated jig number.
  static String _itemIdOf(Map<String, dynamic> job) {
    final run = _text(job['run']);
    final base = '${job['date_key']}-${job['carrier']}';
    return run == null ? base : '$base-$run';
  }

  static String _dateKey(String? date) {
    if (date != null) {
      final digits = date.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length >= 8) return digits.substring(0, 8);
    }
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
  }

  /// Null and empty become null, so the pages show their own "-" placeholder.
  static String? _text(dynamic value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }

  static String? _number(dynamic value, int scale) {
    final parsed = value is num ? value : num.tryParse('${value ?? ''}');
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    final scaled = parsed * scale;
    if (scaled == scaled.roundToDouble()) return scaled.round().toString();
    return scaled.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  static int _asInt(dynamic value) => int.tryParse('${value ?? ''}') ?? 0;

  static String _cell(List<String> cells, int index) =>
      index >= 0 && index < cells.length ? cells[index].trim() : '';
}

class _StageSlot {
  const _StageSlot(this.position, this.name, this.station, this.params);
  final int position;
  final String name;
  final String station;

  /// Values MES reads for this tank (its paramTags); every tank has a time.
  final Set<String> params;
}

class _LineLayout {
  const _LineLayout(this.slots, this.fields, this.readAt);
  final List<_StageSlot> slots;
  final List<MonitorField> fields;
  final DateTime readAt;
}
