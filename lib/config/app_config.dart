import '../data/odd_bar.dart';

/// Central endpoint and line settings. Nothing else in the app should hold a server address.
class AppConfig {
  static const String _mesUrlOverride = String.fromEnvironment('MES_URL');
  static const int mesPort = int.fromEnvironment('MES_PORT', defaultValue: 3012);

  /// Base URL of the KPE MES on one PC ([MesHost]), without a trailing slash.
  ///
  /// Served by an IIS, on any port (pc3 :80, pc4 :8080): `<page origin>/mes/<host>`. Each IIS
  /// passes a short list of MES paths on to the MES of that PC (see web/web.config), so the
  /// browser only ever talks to the IIS it opened, and the same build works on every PC.
  /// Opened as localhost on another port (a dev server): `http://localhost:`[mesPort].
  /// `--dart-define=MES_URL=http://<an IIS>` makes a dev build read through that IIS.
  static String mesUrl(String host) => mesUrlFor(Uri.base, host, override: _mesUrlOverride);

  /// [mesUrl] for a given page address; separate so the rule can be tested.
  static String mesUrlFor(Uri page, String host, {String override = ''}) {
    if (override.isNotEmpty) {
      final base = override.endsWith('/') ? override.substring(0, override.length - 1) : override;
      return '$base/mes/$host';
    }
    final web = page.hasAuthority && (page.scheme == 'http' || page.scheme == 'https');
    final defaultPort = page.port == (page.scheme == 'https' ? 443 : 80);
    // another machine's address, or this machine's IIS on 80/443 (http://localhost/ on pc3)
    if (web && (defaultPort || !_localHosts.contains(page.host))) return '${page.origin}/mes/$host';
    return 'http://${web ? page.host : 'localhost'}:$mesPort';
  }

  static const Set<String> _localHosts = {'localhost', '127.0.0.1', '::1', '[::1]'};
}

/// PCs that run a KPE MES. The name is the path prefix `/mes/<name>` every IIS proxies.
class MesHost {
  static const String pc3 = 'pc3';
  static const String pc4 = 'pc4';
}

/// One production line as the MES Line Recorder knows it.
class MesLineSpec {
  const MesLineSpec(
      {required this.line,
      required this.label,
      required this.host,
      this.rawScale = const {},
      this.device = '',
      this.robotCount = 0,
      this.hasPlcPart = false,
      this.showProgramNo = true,
      this.hasTrend = false,
      this.oddBarRule});

  /// Line id in MES (`/api/line-recorder/jobs?line=`), also the `?tv=` value.
  final String line;

  /// Name shown in the menu and page titles.
  final String label;

  /// PC whose MES records this line ([MesHost]).
  final String host;

  /// MES device of the line PLC. Its tags `CRANE_POS_1..robotCount` hold the stage number each
  /// lifting robot is at (PLC D102, D202, ...).
  final String device;
  final int robotCount;

  /// Multiplier per value key that turns the MES engineering value back into the raw integer
  /// the old API returned. The tables divide it again before showing it.
  final Map<String, int> rawScale;

  /// MES looks up each bar's Part No / Part Name in the PLC for this line.
  final bool hasPlcPart;

  /// The hand-typed Program no. (MES header `PartName`) appears in tables and exports.
  final bool showProgramNo;

  /// MES records datalog groups `<LINE>-<KIND>` for the Graph page.
  final bool hasTrend;

  /// Bars whose times look like an empty load are highlighted (display only). Null: no check.
  final OddBarRule? oddBarRule;

  String get mesUrl => AppConfig.mesUrl(host);
}

class MesLines {
  /// AUTO SN pages divide temperature and voltage by 10 themselves.
  static const MesLineSpec autoSn = MesLineSpec(
      line: 'AUTOTIN',
      label: 'AUTO SN',
      host: MesHost.pc3,
      rawScale: {'temp': 10, 'volt': 10},
      device: 'AUTOTIN',
      robotCount: 5,
      hasPlcPart: true,
      showProgramNo: false,
      hasTrend: true);

  /// AUTO GAMA pages show every value as received.
  static const MesLineSpec autoGama = MesLineSpec(
      line: 'GAMA',
      label: 'AUTO GAMA',
      host: MesHost.pc3,
      device: 'GAMA',
      robotCount: 5,
      hasPlcPart: true,
      showProgramNo: false,
      hasTrend: true);

  /// MES on pc4 stores temperature and voltage x0.1, like AUTO SN. Amp scale is not confirmed,
  /// so it is shown as recorded.
  static const MesLineSpec autoCu = MesLineSpec(
      line: 'AUTOCU',
      label: 'AUTO CU',
      host: MesHost.pc4,
      rawScale: {'temp': 10, 'volt': 10},
      device: 'AUTOCU',
      robotCount: 5,
      hasPlcPart: true,
      showProgramNo: false,
      hasTrend: true);

  /// Times only; Program no. and QTY are typed by hand, as before. The PLC records every cycle,
  /// loaded or not, so bars with odd tank times are marked "probably an empty bar".
  static const MesLineSpec peeling02 = MesLineSpec(
      line: 'PEELING02',
      label: 'PEELING02',
      host: MesHost.pc4,
      device: 'PEELING02',
      robotCount: 1,
      oddBarRule: OddBarRule(
        stations: ['1', '2', '3', '4', '5', '6'],
        // the Electro Cyanide tanks are used in turn: a finished bar has a time in one of them
        oneOfStations: ['7', '8', '9', '10'],
        oneOfName: 'Electro Cyanide tank',
      ));

  static const List<MesLineSpec> all = [autoSn, autoGama, autoCu, peeling02];

  /// Line for a `?tv=` value, any letter case; null when no line has that id.
  static MesLineSpec? byLine(String line) {
    final wanted = line.trim().toUpperCase();
    for (final spec in all) {
      if (spec.line == wanted) return spec;
    }
    return null;
  }
}
