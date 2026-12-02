import 'dart:ui';

/// The game's colours (art/STYLE.md): a night-shift page with warm paper
/// panels, honey wood and amber for "you can act on this".
abstract final class Palette {
  /// Page background: the hospital at night.
  static const Color night = Color(0xFF131B27);
  static const Color nightSoft = Color(0xFF1D2838);
  static const Color nightLine = Color(0xFF31415A);

  /// Outline and bevel of dark keys and played cards.
  static const Color nightDeep = Color(0xFF0A0F17);
  static const Color nightHighlight = Color(0xFF42567A);

  /// The night sky at the top of the title art, so the page continues it.
  static const Color sky = Color(0xFF172543);

  /// A device screen in the office (pager, PC) and the text on it.
  static const Color screen = Color(0xFF24343A);
  static const Color screenText = Color(0xFFB8F0C8);

  /// Paper panels: charts, cards, speech bubbles.
  static const Color paper = Color(0xFFF7EED0);
  static const Color paperLight = Color(0xFFFFFBEA);
  static const Color paperShade = Color(0xFFECD1AE);
  static const Color paperDeep = Color(0xFFD9B591);

  /// Text and outlines on paper. Never pure black.
  static const Color ink = Color(0xFF3A2320);
  static const Color inkSoft = Color(0xFF7A5247);
  static const Color outline = Color(0xFF2A1714);

  static const Color wood = Color(0xFFAC643F);
  static const Color woodLight = Color(0xFFC37D4B);
  static const Color woodDark = Color(0xFF63352E);

  /// The action colour.
  static const Color amber = Color(0xFFF9A959);
  static const Color amberLight = Color(0xFFFCCB7A);
  static const Color amberDeep = Color(0xFFC9772F);

  static const Color sage = Color(0xFF96A678);
  static const Color sageLight = Color(0xFFBCCB9C);
  static const Color sageDeep = Color(0xFF5F7449);
  static const Color teal = Color(0xFF648186);
  static const Color tealLight = Color(0xFF9DBBBD);
  static const Color tealDeep = Color(0xFF3C5A60);
  static const Color red = Color(0xFFD9584A);
  static const Color redLight = Color(0xFFF08C7B);
  static const Color redDeep = Color(0xFF8E2F2B);

  /// Text on the night background.
  static const Color cream = Color(0xFFF7EED0);
  static const Color creamSoft = Color(0xFFB9B6A6);
}

/// Spacing steps, in logical pixels.
abstract final class Space {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// One art pixel of the UI chrome, in logical pixels. Borders, corners and
/// button depth are whole multiples of it.
const double kPixel = 2;

/// Controls never get wider than this; desktops centre them.
const double kMaxContentWidth = 480;
