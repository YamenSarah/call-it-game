import 'package:app/audio/sound_player.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// A paper sheet with a wooden title bar that slides up over the page:
/// the kit's dialog for stats, settings and help.
class PixelSheet extends StatelessWidget {
  const new({required this.title, required this.child, this.icon, super.key});

  final String title;

  /// A pixel icon name shown in the title bar.
  final String? icon;
  final Widget child;

  /// Slides [PixelSheet] up from the bottom, dimming the page behind it.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
    String? icon,
  }) {
    SoundScope.of(context).play(Sfx.sheet);
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close $title',
      barrierColor: const Color(0xB3080C12),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
              child: Material(
                type: MaterialType.transparency,
                child: PixelSheet(
                  title: title,
                  icon: icon,
                  child: builder(context),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    padding: EdgeInsets.zero,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: Palette.wood,
          child: Padding(
            padding: const EdgeInsets.only(left: Space.m),
            child: Row(
              children: [
                if (icon case final icon?) ...[
                  PixelIcon(icon),
                  const SizedBox(width: Space.s),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: GameText.heading.copyWith(color: Palette.paper),
                  ),
                ),
                PixelIconButton(
                  key: const Key('sheet-close'),
                  icon: Icons.close,
                  tooltip: 'Close',
                  kind: PixelButtonKind.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
        const ColoredBox(
          color: Palette.woodDark,
          child: SizedBox(height: kPixel),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.l),
            child: DefaultTextStyle(style: GameText.body.onPaper, child: child),
          ),
        ),
      ],
    ),
  );
}
