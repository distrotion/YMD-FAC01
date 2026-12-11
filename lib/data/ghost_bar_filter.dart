/// Drops the "ghost" bars Line Recorder can create when the PLC reply it reads is wrong for a
/// moment (a bar number that is really a timer value, seen at one stage for a few seconds).
///
/// A bar is kept when its record makes sense for a plating line:
/// - it went through at least [_wholeRunSteps] stages, or
/// - it is still running and started at the loading station (a bar just loaded), or
/// - it was already on the line when recording began that day (its first stage can be anywhere).
/// Everything else is a short record that appeared mid-line or ended almost at once: hidden.
/// Nothing is deleted in MES; the bars are only left out of what this app shows.
List<Map<String, dynamic>> withoutGhostBars(List<Map<String, dynamic>> jobs) {
  if (jobs.isEmpty) return jobs;
  final recordingStart = jobs.map(_enterMs).reduce((a, b) => a < b ? a : b);
  return [
    for (final job in jobs)
      if (_isPlausible(job, recordingStart)) job,
  ];
}

const int _wholeRunSteps = 5;
const int _onLineAtStartMs = 10 * 60 * 1000;
const String _loadingStation = '1';

bool _isPlausible(Map<String, dynamic> job, int recordingStart) {
  final stations = _stationsOf(job);
  if (stations.length >= _wholeRunSteps) return true;
  if (_enterMs(job) - recordingStart <= _onLineAtStartMs) return true;
  final fromLoading = stations.isEmpty || stations.first == _loadingStation;
  final running = '${job['status']}' != 'complete';
  return fromLoading && running;
}

List<String> _stationsOf(Map<String, dynamic> job) {
  final steps = job['steps'];
  if (steps is! List) return const [];
  return [
    for (final step in steps)
      if (step is Map) '${step['station']}',
  ];
}

int _enterMs(Map<String, dynamic> job) => int.tryParse('${job['enter_at'] ?? ''}') ?? 0;
