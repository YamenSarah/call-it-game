import 'package:app/ui/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The typefaces (assets/fonts): Jersey for the game's voice (titles,
/// buttons, labels) and Nunito for anything a clinician reads (complaints,
/// findings, pearls), which is never a pixel font.
///
/// Jersey is a pixel face drawn once per pixel size, so each family is only
/// ever used at a whole multiple of its own size: that keeps every stroke
/// on the pixel grid and the letters easy to tell apart. (The first pixel
/// face, Pixelify Sans, was hard to read at small sizes: its C and O, and
/// its 5 and S, looked alike.)
abstract final class Fonts {
  /// Drawn on a 10 px grid: the logo and titles, at 30 and 60.
  static const String pixel10 = 'Jersey10';

  /// Drawn on a 15 px grid: small labels, at 15.
  static const String pixel15 = 'Jersey15';

  /// Drawn on a 20 px grid: buttons, headings and office bubbles, at 20.
  static const String pixel20 = 'Jersey20';
  static const String body = 'Nunito';
}

/// A pixel style. The Jersey families have one weight.
TextStyle _pixel(String family, double size, {double? height}) => TextStyle(
  fontFamily: family,
  fontSize: size,
  height: height,
  fontWeight: FontWeight.w400,
);

/// Nunito is variable; the weight axis is set with the style.
TextStyle _body(double size, int weight, {double? height}) => TextStyle(
  fontFamily: Fonts.body,
  fontSize: size,
  height: height,
  fontWeight: FontWeight.values[(weight ~/ 100) - 1],
  fontVariations: [FontVariation.weight(weight.toDouble())],
);

abstract final class GameText {
  /// The logo.
  static final TextStyle logo = _pixel(Fonts.pixel10, 60, height: 1);

  /// Screen and sheet titles, result labels.
  static final TextStyle title = _pixel(Fonts.pixel10, 30, height: 1);

  /// Panel headings.
  static final TextStyle heading = _pixel(Fonts.pixel20, 20, height: 1.1);

  /// Button labels.
  static final TextStyle button = _pixel(Fonts.pixel20, 20, height: 1.1);

  /// Small caps-style labels: "TODAY", "INTERN", card names.
  static final TextStyle label = _pixel(
    Fonts.pixel15,
    15,
    height: 1.1,
  ).copyWith(letterSpacing: 1);

  /// [label] set tighter, for names under icons (cards, tabs).
  static final TextStyle labelSmall = label.copyWith(letterSpacing: 0);

  /// Speech and sign bubbles in the office scene, in art pixels.
  static final TextStyle bubble = _pixel(Fonts.pixel20, 20, height: 1.1);

  /// Numbers: scores, counts, streaks, clock times. Always the readable
  /// face, so figures line up in columns and never read as letters.
  static final TextStyle number = _body(
    20,
    900,
    height: 1,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// The one big number on a panel: the score, the streak.
  static final TextStyle numberLarge = number.copyWith(fontSize: 26);

  /// [number] at label size, to sit in a line of small pixel text.
  static final TextStyle numberSmall = number.copyWith(fontSize: 14);

  /// Clinical and explanatory text.
  static final TextStyle body = _body(15, 600, height: 1.35);
  static final TextStyle bodyLarge = _body(17, 700, height: 1.3);
  static final TextStyle bodySmall = _body(13, 600, height: 1.3);
}

extension GameTextColor on TextStyle {
  TextStyle get onPaper => copyWith(color: Palette.ink);
  TextStyle get onPaperSoft => copyWith(color: Palette.inkSoft);
  TextStyle get onNight => copyWith(color: Palette.cream);
  TextStyle get onNightSoft => copyWith(color: Palette.creamSoft);
}
