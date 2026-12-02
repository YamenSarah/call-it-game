import 'package:app/ui/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The two typefaces (assets/fonts): Pixelify Sans for the game's voice
/// (titles, buttons, labels) and Nunito for anything a clinician reads
/// (complaints, findings, pearls), which is never a pixel font.
abstract final class Fonts {
  static const String pixel = 'PixelifySans';
  static const String body = 'Nunito';
}

/// Both fonts are variable; the weight axis is set with the style.
TextStyle _style(
  String family,
  double size,
  int weight, {
  double? height,
  double? spacing,
  Color? color,
}) => TextStyle(
  fontFamily: family,
  fontSize: size,
  height: height,
  letterSpacing: spacing,
  color: color,
  fontWeight: FontWeight.values[(weight ~/ 100) - 1],
  fontVariations: [FontVariation.weight(weight.toDouble())],
);

abstract final class GameText {
  /// The logo.
  static final TextStyle logo = _style(Fonts.pixel, 56, 700, height: 1);

  /// Screen and sheet titles, result labels.
  static final TextStyle title = _style(Fonts.pixel, 24, 600, height: 1.1);

  /// Panel headings.
  static final TextStyle heading = _style(Fonts.pixel, 18, 600, height: 1.15);

  /// Button labels.
  static final TextStyle button = _style(Fonts.pixel, 18, 600, height: 1.1);

  /// Small caps-style labels: "TODAY", "INTERN", card names.
  static final TextStyle label = _style(
    Fonts.pixel,
    13,
    500,
    height: 1.1,
    spacing: 0.6,
  );

  /// [label] one step smaller, for names under icons (cards, tabs).
  static final TextStyle labelSmall = label.copyWith(
    fontSize: 11,
    letterSpacing: 0,
  );

  /// Speech and sign bubbles in the office scene, in art pixels.
  static final TextStyle bubble = label.copyWith(
    fontSize: 9,
    height: 1.2,
    letterSpacing: 0,
  );

  /// Numbers: scores, counts, streaks, clock times. Always the readable
  /// face, because the pixel face's 5 and S (and 2 and Z) look alike.
  static final TextStyle number = _style(
    Fonts.body,
    20,
    900,
    height: 1,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// The one big number on a panel: the score, the streak.
  static final TextStyle numberLarge = number.copyWith(fontSize: 26);

  /// [number] at label size, to sit in a line of small pixel text.
  static final TextStyle numberSmall = number.copyWith(fontSize: 13);

  /// Clinical and explanatory text.
  static final TextStyle body = _style(Fonts.body, 15, 600, height: 1.35);
  static final TextStyle bodyLarge = _style(Fonts.body, 17, 700, height: 1.3);
  static final TextStyle bodySmall = _style(Fonts.body, 13, 600, height: 1.3);
}

extension GameTextColor on TextStyle {
  TextStyle get onPaper => copyWith(color: Palette.ink);
  TextStyle get onPaperSoft => copyWith(color: Palette.inkSoft);
  TextStyle get onNight => copyWith(color: Palette.cream);
  TextStyle get onNightSoft => copyWith(color: Palette.creamSoft);
}
