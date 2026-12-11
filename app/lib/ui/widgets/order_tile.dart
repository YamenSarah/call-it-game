import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// A square tile for a grid of orders (scans, bedside tests): icon on top,
/// label and minutes under it. Ordered tiles lie flat with a check.
class OrderTile extends StatelessWidget {
  const new({
    required this.label,
    required this.minutes,
    required this.status,
    required this.icon,
    this.onTap,
    super.key,
  });

  final String label;
  final int minutes;
  final OrderStatus status;
  final String icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ordered = status == OrderStatus.ordered;
    final faded = status == OrderStatus.tooLong;
    return Semantics(
      button: !ordered,
      enabled: onTap != null,
      selected: status == OrderStatus.selected,
      label: switch (status) {
        OrderStatus.ordered => '$label, ordered',
        OrderStatus.tooLong => '$label, $minutes minutes, not enough time',
        _ => '$label, $minutes minutes',
      },
      excludeSemantics: true,
      onTap: onTap,
      child: PixelPressable(
        onTap: onTap,
        builder: (context, {required pressed}) => CustomPaint(
          painter: PixelBoxPainter(
            OrderOption.styleFor(status),
            pressed: pressed || ordered,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Space.xs,
                Space.s + (pressed || ordered ? kPixel : 0),
                Space.xs,
                Space.s + (pressed || ordered ? 0 : kPixel),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PixelIcon(
                    ordered || status == OrderStatus.selected ? 'check' : icon,
                    opacity: faded ? 0.5 : 1,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GameText.bodySmall.copyWith(
                      color: faded ? Palette.inkSoft : Palette.ink,
                      fontWeight: FontWeight.w800,
                      fontVariations: const [FontVariation.weight(800)],
                    ),
                  ),
                  Text(
                    '$minutes min',
                    style: GameText.numberSmall.copyWith(
                      color: Palette.inkSoft,
                    ),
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
