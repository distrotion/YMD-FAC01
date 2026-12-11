class TrendVAR {
  /// Time ranges offered on the page: label -> hours back from now.
  static const Map<String, int> ranges = {
    '1 hour': 1,
    '8 hours': 8,
    '24 hours': 24,
    '7 days': 168,
    '30 days': 720,
    '90 days': 2160,
  };

  /// The graphs follow the line by themselves only on short ranges; a long range is read on demand.
  static const int autoRefreshMaxHours = 24;
  static const Duration autoRefreshEvery = Duration(seconds: 30);

  /// One small chart per channel.
  static const double chartMinWidth = 420;
  static const double chartHeight = 210;
  static const double chartGap = 12;

  /// Readable names for the kinds, by the end of the MES group name.
  static const Map<String, String> titleOfKind = {
    'TEMP': 'Temperature (°C)',
    'AMP': 'Current (A)',
    'VOLT': 'Voltage (V)',
    'RPM': 'Speed (rpm)',
  };

  static String titleOf(String kind) => titleOfKind[kind] ?? kind;

  static const Map<String, String> unitOfKind = {
    'TEMP': '°C',
    'AMP': 'A',
    'VOLT': 'V',
    'RPM': 'rpm',
  };

  static String unitOf(String kind) => unitOfKind[kind] ?? '';

  /// Window widths offered in the chart popup.
  static const Map<String, Duration> popupSpans = {
    '1 hour': Duration(hours: 1),
    '8 hours': Duration(hours: 8),
    '24 hours': Duration(hours: 24),
    '7 days': Duration(days: 7),
  };

  /// MES keeps datalog values this many days; the popup's day picker goes back as far.
  static const int keptDays = 90;

  /// Order of the kind buttons; the first one present is shown when the page opens.
  static const List<String> kindOrder = ['TEMP', 'AMP', 'VOLT', 'RPM'];

  /// Kinds whose axis starts at 0: a rectifier that is off reads 0, and 0 must look like off.
  static const Set<String> zeroBasedKinds = {'AMP', 'VOLT', 'RPM'};
}
