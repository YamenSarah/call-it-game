import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// A small labelled tag: a rank, a vital sign, a count.
class PixelChip extends StatelessWidget {
  const new({
    required this.label,
    this.value,
    this.icon,
    this.style = PixelBoxStyle.paperInset,
    this.onNight = false,
    super.key,
  });

  /// Small-caps name, for example "HR".
  final String label;

  /// The reading next to it, for example "104".
  final String? value;
  final String? icon;
  final PixelBoxStyle style;

  /// Light text, for chips with a dark [style].
  final bool onNight;

  @override
  Widget build(BuildContext context) {
    final strong = onNight ? Palette.cream : Palette.ink;
    final soft = onNight ? Palette.creamSoft : Palette.inkSoft;
    return PixelPanel(
      style: style,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            PixelIcon(icon, scale: 1),
            const SizedBox(width: Space.xs),
          ],
          Text(
            label.toUpperCase(),
            style: GameText.label.copyWith(
              color: value == null ? strong : soft,
            ),
          ),
          if (value case final value?) ...[
            const SizedBox(width: Space.xs),
            Text(value, style: GameText.numberSmall.copyWith(color: strong)),
          ],
        ],
      ),
    );
  }
}
