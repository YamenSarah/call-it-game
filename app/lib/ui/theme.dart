import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The app theme: night page, paper surfaces, amber actions. The kit's own
/// widgets (lib/ui/widgets) read [Palette] directly; this keeps stock
/// Material widgets (text fields, list tiles, progress) in the same look.
ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Palette.amber,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Palette.amber,
        onPrimary: Palette.ink,
        secondary: Palette.sage,
        onSecondary: Palette.ink,
        surface: Palette.night,
        onSurface: Palette.cream,
        surfaceContainerHigh: Palette.nightSoft,
        surfaceContainerHighest: Palette.nightLine,
        error: Palette.red,
        onError: Palette.cream,
        outline: Palette.nightLine,
      );
  final base = ThemeData(colorScheme: scheme, fontFamily: Fonts.body);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.night,
    textTheme: base.textTheme
        .copyWith(
          headlineSmall: GameText.title,
          titleLarge: GameText.title,
          titleMedium: GameText.bodyLarge,
          titleSmall: GameText.heading,
          labelLarge: GameText.label,
          labelMedium: GameText.label,
          bodyLarge: GameText.bodyLarge,
          bodyMedium: GameText.body,
          bodySmall: GameText.bodySmall,
        )
        .apply(bodyColor: Palette.cream, displayColor: Palette.cream),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Palette.paper,
      hintStyle: GameText.body.onPaperSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: _inputBorder(Palette.outline),
      enabledBorder: _inputBorder(Palette.outline),
      disabledBorder: _inputBorder(Palette.inkSoft),
      focusedBorder: _inputBorder(Palette.amberDeep, width: 3),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Palette.amberDeep,
      selectionColor: Palette.amberLight,
      selectionHandleColor: Palette.amberDeep,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Palette.amber,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

OutlineInputBorder _inputBorder(Color color, {double width = 2}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(2),
      borderSide: BorderSide(color: color, width: width),
    );
