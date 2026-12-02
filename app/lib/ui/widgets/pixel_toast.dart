import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// A short message that pops up over the page and goes away by itself.
abstract final class PixelToast {
  static void show(BuildContext context, String message, {String? icon}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 3),
          content: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
              child: PixelPanel(
                child: Row(
                  children: [
                    if (icon != null) ...[
                      PixelIcon(icon),
                      const SizedBox(width: Space.s),
                    ],
                    Expanded(
                      child: Text(message, style: GameText.body.onPaper),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }
}
