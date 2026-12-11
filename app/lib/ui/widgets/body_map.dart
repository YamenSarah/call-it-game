import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// The parts of the body a [BodyMap] can examine.
enum BodyZone {
  head('Head'),
  neck('Neck'),
  lungs('Lungs'),
  heart('Heart'),
  abdomen('Abdomen'),
  limbs('Limbs');

  new(this.label);

  final String label;
}

/// A front-view pixel body to examine: tap a part to examine it. Parts
/// already examined turn sage with a check; parts that would take too long
/// fade. Each part is its own button, so it works with a keyboard and a
/// screen reader too.
class BodyMap extends StatelessWidget {
  const new({
    required this.statusOf,
    required this.onTap,
    this.height = 220,
    super.key,
  });

  /// Where each part stands.
  final OrderStatus Function(BodyZone zone) statusOf;
  final ValueChanged<BodyZone> onTap;

  /// Screen height of the figure; the width follows.
  final double height;

  /// The figure on a 24 x 40 art-pixel grid: each part as one or more
  /// rectangles (left, top, width, height).
  static const Map<BodyZone, List<(int, int, int, int)>> parts = {
    BodyZone.head: [(9, 0, 6, 7)],
    BodyZone.neck: [(10, 7, 4, 2)],
    BodyZone.lungs: [(7, 9, 5, 8)],
    BodyZone.heart: [(12, 9, 5, 8)],
    BodyZone.abdomen: [(8, 17, 8, 7)],
    BodyZone.limbs: [
      (3, 9, 4, 14),
      (17, 9, 4, 14),
      (8, 24, 4, 16),
      (12, 24, 4, 16),
    ],
  };

  static const int _columns = 24;
  static const int _rows = 40;

  @override
  Widget build(BuildContext context) {
    final unit = height / _rows;
    return SizedBox(
      width: unit * _columns,
      height: height,
      child: Stack(
        children: [
          for (final MapEntry(key: zone, value: rects) in parts.entries)
            for (final (index, (left, top, width, rows)) in rects.indexed)
              Positioned(
                left: left * unit,
                top: top * unit,
                width: width * unit,
                height: rows * unit,
                child: _Part(
                  key: Key('body-${zone.name}${index == 0 ? '' : '-$index'}'),
                  zone: zone,
                  status: statusOf(zone),
                  // Only the first rectangle of a part speaks for it.
                  announce: index == 0,
                  // The neck is too small to label.
                  showLabel:
                      index == 0 &&
                      zone != BodyZone.limbs &&
                      zone != BodyZone.neck,
                  onTap: () => onTap(zone),
                ),
              ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const new({
    required this.zone,
    required this.status,
    required this.announce,
    required this.showLabel,
    required this.onTap,
    super.key,
  });

  final BodyZone zone;
  final OrderStatus status;
  final bool announce;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tappable = status == OrderStatus.open;
    final (fill, edge) = switch (status) {
      OrderStatus.open => (Palette.paperShade, Palette.wood),
      OrderStatus.selected => (Palette.amber, Palette.amberDeep),
      OrderStatus.ordered => (Palette.sageLight, Palette.sageDeep),
      OrderStatus.tooLong => (Palette.paperDeep, Palette.inkSoft),
    };
    final part = PixelPressable(
      onTap: tappable ? onTap : null,
      builder: (context, {required pressed}) => DecoratedBox(
        decoration: BoxDecoration(
          color: pressed ? Palette.amberLight : fill,
          border: Border.all(color: edge, width: kPixel),
        ),
        child: showLabel
            ? Center(
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Text(
                      zone.label.toUpperCase(),
                      style: GameText.labelSmall.copyWith(color: Palette.ink),
                    ),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
    if (!announce) return ExcludeSemantics(child: part);
    return Semantics(
      button: true,
      enabled: tappable,
      label: switch (status) {
        OrderStatus.ordered => 'Examine ${zone.label}, done',
        OrderStatus.tooLong => 'Examine ${zone.label}, not enough time',
        _ => 'Examine ${zone.label}',
      },
      excludeSemantics: true,
      onTap: tappable ? onTap : null,
      child: part,
    );
  }
}
