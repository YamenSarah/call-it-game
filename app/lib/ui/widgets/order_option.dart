import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// Where an orderable item stands.
enum OrderStatus {
  /// Can be ordered.
  open,

  /// Picked for the next order, not sent yet.
  selected,

  /// Ordered and paid for; its result is shown.
  ordered,

  /// Costs more minutes than are left.
  tooLong,
}

/// One thing a player can order in a workup sheet: a question, a lab, a
/// scan or a bedside test, with what it costs in minutes. Once ordered it
/// lies flat and shows its [result] under the label.
class OrderOption extends StatelessWidget {
  const new({
    required this.label,
    required this.minutes,
    required this.status,
    this.onTap,
    this.result,
    this.icon,
    super.key,
  });

  final String label;
  final int minutes;
  final OrderStatus status;

  /// Null leaves it untappable (ordered, or too long).
  final VoidCallback? onTap;

  /// What the order showed; shown once [status] is ordered.
  final String? result;

  /// A pixel icon before the label.
  final String? icon;

  static const PixelBoxStyle _open = PixelBoxStyle(
    fill: Palette.paperLight,
    highlight: Palette.paperLight,
    base: Palette.paperDeep,
    depth: 1,
  );

  static const PixelBoxStyle _selected = PixelBoxStyle(
    fill: Palette.amber,
    highlight: Palette.amberLight,
    base: Palette.amberDeep,
    depth: 1,
  );

  static const PixelBoxStyle _ordered = PixelBoxStyle(
    fill: Palette.sageLight,
    outline: Palette.sageDeep,
    base: Palette.sageLight,
    depth: 1,
  );

  static const PixelBoxStyle _tooLong = PixelBoxStyle(
    fill: Palette.paperShade,
    outline: Palette.inkSoft,
    base: Palette.paperShade,
    depth: 1,
  );

  static PixelBoxStyle styleFor(OrderStatus status) => switch (status) {
    OrderStatus.open => _open,
    OrderStatus.selected => _selected,
    OrderStatus.ordered => _ordered,
    OrderStatus.tooLong => _tooLong,
  };

  @override
  Widget build(BuildContext context) {
    final ordered = status == OrderStatus.ordered;
    final faded = status == OrderStatus.tooLong;
    final textStyle = faded ? GameText.body.onPaperSoft : GameText.body.onPaper;
    return Semantics(
      button: !ordered,
      enabled: onTap != null,
      selected: status == OrderStatus.selected,
      label: switch (status) {
        OrderStatus.ordered => '$label: ${result ?? ''}',
        OrderStatus.tooLong => '$label, $minutes minutes, not enough time',
        _ => '$label, $minutes minutes',
      },
      excludeSemantics: true,
      onTap: onTap,
      child: PixelPressable(
        onTap: onTap,
        builder: (context, {required pressed}) => CustomPaint(
          painter: PixelBoxPainter(
            styleFor(status),
            pressed: pressed || ordered,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Space.m,
                Space.s + (pressed || ordered ? kPixel : 0),
                Space.m,
                Space.s + (pressed || ordered ? 0 : kPixel),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (icon case final icon?) ...[
                        PixelIcon(icon, scale: 1, opacity: faded ? 0.5 : 1),
                        const SizedBox(width: Space.s),
                      ],
                      if (status == OrderStatus.selected || ordered) ...[
                        const PixelIcon('check', scale: 1),
                        const SizedBox(width: Space.s),
                      ],
                      Expanded(
                        child: Text(
                          label,
                          style: textStyle.copyWith(
                            fontWeight: FontWeight.w800,
                            fontVariations: const [FontVariation.weight(800)],
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      Text(
                        '$minutes min',
                        style: GameText.numberSmall.copyWith(
                          color: faded ? Palette.inkSoft : Palette.ink,
                        ),
                      ),
                    ],
                  ),
                  if (ordered && result != null) ...[
                    const SizedBox(height: Space.xs),
                    Text(result!, style: GameText.body.onPaper),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
