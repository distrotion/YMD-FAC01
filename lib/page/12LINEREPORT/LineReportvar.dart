/// Day picked on the report page of each line, kept while the app is open.
class LineReportVar {
  static final Map<String, String> _selectedDateOfLine = {};

  /// `YYYY-MM-DD`; today until the user picks a day.
  static String selectedDate(String line) => _selectedDateOfLine[line] ?? _dayText(DateTime.now());

  static void selectDate(String line, DateTime day) => _selectedDateOfLine[line] = _dayText(day);

  static String _dayText(DateTime day) => '${day.toLocal()}'.split(' ')[0];
}
