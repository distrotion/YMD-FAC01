class LineMonitorVAR {
  /// How often the line state is read from MES.
  static const Duration pollEvery = Duration(seconds: 2);

  /// Below this width per stage (a phone) the line scrolls sideways instead of fitting.
  static const double minSlotWidth = 22;

  static const double minTankHeight = 240;
  static const double maxTankHeight = 720;

  /// Height of the robot rail above the tanks.
  static const double railHeight = 54;

  /// Liquid level: the share of the tank, from the rim down, that is empty.
  static const double liquidTop = 0.14;

  /// How long a robot takes to slide to its new stage on screen.
  static const Duration robotGlide = Duration(milliseconds: 900);
}
