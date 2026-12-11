/// Central endpoint and line settings. Nothing else in the app should hold a server address.
class AppConfig {
  static const String _mesUrlOverride = String.fromEnvironment('MES_URL');
  static const int mesPort = int.fromEnvironment('MES_PORT', defaultValue: 3012);

  /// Base URL of the KPE MES backend, without a trailing slash.
  ///
  /// Default when the page is served on port 80/443 (IIS): the page's own origin. IIS passes a
  /// short list of `/api` paths on to MES (see web/web.config), so other PCs need no MES port open.
  /// Any other port (a dev server): the page's host on [mesPort].
  /// Override at build time with `--dart-define=MES_URL=http://host:port`.
  static String get mesBaseUrl {
    if (_mesUrlOverride.isNotEmpty) {
      return _mesUrlOverride.endsWith('/')
          ? _mesUrlOverride.substring(0, _mesUrlOverride.length - 1)
          : _mesUrlOverride;
    }
    final page = Uri.base;
    final servedByIis = page.hasAuthority && (page.scheme == 'http' || page.scheme == 'https') &&
        page.port == (page.scheme == 'https' ? 443 : 80);
    if (servedByIis) return page.origin;
    final host = page.host.isEmpty ? 'localhost' : page.host;
    return 'http://$host:$mesPort';
  }
}

/// One production line as the MES Line Recorder knows it.
class MesLineSpec {
  const MesLineSpec(
      {required this.line,
      this.rawScale = const {},
      this.device = '',
      this.robotCount = 0,
      this.hasPlcPart = false,
      this.showProgramNo = true});

  /// Line id in MES (`/api/line-recorder/jobs?line=`).
  final String line;

  /// MES device of the line PLC. Its tags `CRANE_POS_1..robotCount` hold the stage number each
  /// lifting robot is at (PLC D102, D202, ...).
  final String device;
  final int robotCount;

  /// Multiplier per value key that turns the MES engineering value back into the raw integer
  /// the old API returned. The old pages of that line divide it again before showing it.
  final Map<String, int> rawScale;

  /// MES looks up each bar's Part No / Part Name in the PLC for this line.
  final bool hasPlcPart;

  /// The hand-typed Program no. (MES header `PartName`) appears in tables and exports.
  final bool showProgramNo;
}

class MesLines {
  /// AUTO SN pages divide temperature and voltage by 10 themselves.
  static const MesLineSpec autoSn =
      MesLineSpec(
      line: 'AUTOTIN',
      rawScale: {'temp': 10, 'volt': 10},
      device: 'AUTOTIN',
      robotCount: 5,
      hasPlcPart: true,
      showProgramNo: false);

  /// AUTO GAMA pages show every value as received.
  static const MesLineSpec autoGama =
      MesLineSpec(
      line: 'GAMA', device: 'GAMA', robotCount: 5, hasPlcPart: true, showProgramNo: false);
}
