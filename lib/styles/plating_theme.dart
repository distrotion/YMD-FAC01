import 'package:flutter/material.dart';

/// Colours and type for the whole app. Pages take their colours from here, not from literals.
class PlatingColors {
  static const Color ink = Color(0xFF10233F);
  static const Color inkSoft = Color(0xFF55657C);
  static const Color floor = Color(0xFFEDF0F3);
  static const Color panel = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFC5CED9);
  static const Color rowAlt = Color(0xFFF3F6F9);
  static const Color alarm = Color(0xFFC0392B);
  static const Color live = Color(0xFF1F9E8A);

  /// Row of a bar that is probably empty (odd tank times): a tint, not an alarm.
  static const Color suspectRow = Color(0xFFFBE0D3);
  static const Color suspectInk = Color(0xFFB4532A);

  /// Row of a bar whose record is incomplete (MES lost part of its run): neutral, not a warning.
  static const Color incompleteRow = Color(0xFFE4E7EC);
  static const Color incompleteInk = Color(0xFF5B6576);

  /// Lifting robots: hoist yellow, so they never read as a bath colour.
  static const Color robot = Color(0xFFF2B705);

  /// Colour of line [index] out of [count] on a graph: evenly spread hues, dark enough to read
  /// on a white panel.
  static Color seriesColor(int index, int count) {
    final hue = (205 + index * 360 / (count < 1 ? 1 : count)) % 360;
    return HSLColor.fromAHSL(1, hue, 0.62, index.isEven ? 0.40 : 0.52).toColor();
  }
}

class PlatingText {
  static const String family = 'Sarabun';

  static const TextStyle pageTitle = TextStyle(
      fontFamily: family, fontSize: 24, fontWeight: FontWeight.w700, color: PlatingColors.ink);
  static const TextStyle body =
      TextStyle(fontFamily: family, fontSize: 13, color: PlatingColors.inkSoft);
  static const TextStyle stageName = TextStyle(
      fontFamily: family, fontSize: 12, height: 1.2, color: PlatingColors.inkSoft);
  static const TextStyle jig = TextStyle(
      fontFamily: family,
      fontSize: 30,
      height: 1.0,
      fontWeight: FontWeight.w700,
      color: PlatingColors.ink,
      fontFeatures: [FontFeature.tabularFigures()]);
  static const TextStyle robot = TextStyle(
      fontFamily: family, fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF10233F));
  static const TextStyle value = TextStyle(
      fontFamily: family,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: PlatingColors.ink,
      fontFeatures: [FontFeature.tabularFigures()]);
}

/// What is in a tank. The colour of a stage tells the operator the chemistry at a glance.
enum BathKind { handling, rinse, alkaline, acid, copper, nickel, tin, treatment, other }

class Bath {
  static const Map<BathKind, Color> colorOf = {
    BathKind.handling: Color(0xFF10233F),
    BathKind.rinse: Color(0xFF3B8FCB),
    BathKind.alkaline: Color(0xFF1F9E8A),
    BathKind.acid: Color(0xFFD9902B),
    BathKind.copper: Color(0xFFB85C38),
    BathKind.nickel: Color(0xFF5C8F6B),
    BathKind.tin: Color(0xFF6B7FA8),
    BathKind.treatment: Color(0xFF8A5FB5),
    BathKind.other: Color(0xFF8A94A3),
  };

  static const Map<BathKind, String> labelOf = {
    BathKind.handling: 'Load / unload',
    BathKind.rinse: 'Rinse',
    BathKind.alkaline: 'Degreasing',
    BathKind.acid: 'Acid / activation',
    BathKind.copper: 'Copper',
    BathKind.nickel: 'Nickel',
    BathKind.tin: 'Tin',
    BathKind.treatment: 'Treatment',
    BathKind.other: 'Other',
  };

  /// Reads the bath kind from the stage name the plant already uses. Order matters:
  /// "Electro Cathodic (Cu)" is a degreasing tank, "Nickel-Tin" is a tin alloy tank.
  static BathKind kindOf(String stageName) {
    final name = stageName.toLowerCase();
    bool has(String pattern) => RegExp(pattern).hasMatch(name);
    if (has(r'load')) return BathKind.handling;
    if (has(r'rinse|shower|spray')) return BathKind.rinse;
    if (has(r'degreas|electro|neutral')) return BathKind.alkaline;
    if (has(r'\bsn\b|tin')) return BathKind.tin;
    if (has(r'\bcu\b|copper|coper')) return BathKind.copper;
    if (has(r"nickel|\bni\b")) return BathKind.nickel;
    if (has(r'acid|activat')) return BathKind.acid;
    if (has(r'chromate|post|polish|treat')) return BathKind.treatment;
    return BathKind.other;
  }
}
