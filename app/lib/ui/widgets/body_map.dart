import 'package:app/audio/sound_player.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/body_zones.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// The parts of the body a [BodyMap] can examine.
enum BodyZone {
  head('Head', 'h'),
  neck('Neck', 'n'),
  lungs('Lungs', 'l'),
  heart('Heart', 'c'),
  abdomen('Abdomen', 'a'),
  limbs('Limbs', 'm');

  new(this.label, this.letter);

  final String label;

  /// Its letter in [bodyZoneRows].
  final String letter;
}

/// A front-view pixel figure to examine (PixelLab art, `docs/art.md`), with
/// a tag for each part on either side. Tap a part on the figure or its tag
/// to examine it. Examined parts tint sage and their tag shows a check;
/// parts that would take too long fade. The tags are the buttons a keyboard
/// and a screen reader use.
class BodyMap extends StatefulWidget {
  const new({
    required this.statusOf,
    required this.onTap,
    this.scale = 2,
    super.key,
  });

  /// Where each part stands.
  final OrderStatus Function(BodyZone zone) statusOf;
  final ValueChanged<BodyZone> onTap;

  /// Screen pixels per art pixel; whole numbers keep the art sharp.
  final int scale;

  static const String asset = 'assets/images/exam/body.png';

  /// The tags: which side, where the tag sits (art rows from the top) and
  /// the art pixel its line points at.
  static const Map<BodyZone, (bool, int, (int, int))> tags = {
    BodyZone.head: (true, 8, (22, 8)),
    BodyZone.lungs: (true, 32, (17, 29)),
    BodyZone.limbs: (true, 76, (15, 82)),
    BodyZone.neck: (false, 8, (28, 19)),
    BodyZone.heart: (false, 32, (28, 31)),
    BodyZone.abdomen: (false, 56, (28, 46)),
  };

  /// The part under an art pixel, if any.
  static BodyZone? zoneAt(int x, int y) {
    if (x < 0 || y < 0 || x >= bodyArtWidth || y >= bodyArtHeight) {
      return null;
    }
    final letter = bodyZoneRows[y][x];
    for (final zone in BodyZone.values) {
      if (zone.letter == letter) return zone;
    }
    return null;
  }

  static const double tagWidth = 84;
  static const double _gap = Space.l;

  @override
  State<BodyMap> createState() => _BodyMapState();
}

class _BodyMapState extends State<BodyMap> {
  BodyZone? _hovered;
  BodyZone? _pressed;

  bool _open(BodyZone? zone) =>
      zone != null && widget.statusOf(zone) == OrderStatus.open;

  BodyZone? _zoneAt(Offset local) =>
      BodyMap.zoneAt(local.dx ~/ widget.scale, local.dy ~/ widget.scale);

  void _tap(BodyZone zone) {
    if (!_open(zone)) return;
    SoundScope.of(context).play(Sfx.tap);
    widget.onTap(zone);
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale.toDouble();
    final figureWidth = bodyArtWidth * scale;
    final figureHeight = bodyArtHeight * scale;
    const side = BodyMap.tagWidth + BodyMap._gap;
    final figure = MouseRegion(
      cursor: _open(_hovered)
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onHover: (event) {
        final zone = _zoneAt(event.localPosition);
        if (zone != _hovered) setState(() => _hovered = zone);
      },
      onExit: (_) => setState(() => _hovered = null),
      child: GestureDetector(
        onTapDown: (details) {
          final zone = _zoneAt(details.localPosition);
          if (_open(zone)) setState(() => _pressed = zone);
        },
        onTapCancel: () => setState(() => _pressed = null),
        onTapUp: (details) {
          setState(() => _pressed = null);
          if (_zoneAt(details.localPosition) case final zone?) _tap(zone);
        },
        child: CustomPaint(
          foregroundPainter: _TintPainter(
            scale: scale,
            tintOf: (zone) => switch (widget.statusOf(zone)) {
              OrderStatus.ordered => Palette.sage,
              OrderStatus.selected => Palette.amber,
              OrderStatus.tooLong => Palette.paperShade,
              OrderStatus.open when zone == _pressed => Palette.amber,
              OrderStatus.open when zone == _hovered => Palette.amberLight,
              OrderStatus.open => null,
            },
          ),
          child: Image.asset(
            BodyMap.asset,
            width: figureWidth,
            height: figureHeight,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    return SizedBox(
      width: figureWidth + side * 2,
      height: figureHeight,
      child: Stack(
        children: [
          Positioned(left: side, top: 0, child: figure),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _LeaderPainter(
                  scale: scale,
                  figureLeft: side,
                  tagEdge: BodyMap.tagWidth,
                  live: (zone) => widget.statusOf(zone) != OrderStatus.tooLong,
                ),
              ),
            ),
          ),
          for (final MapEntry(key: zone, value: (left, row, _))
              in BodyMap.tags.entries)
            Positioned(
              left: left ? 0 : side + figureWidth + BodyMap._gap,
              top: row * scale,
              width: BodyMap.tagWidth,
              child: FractionalTranslation(
                translation: const Offset(0, -0.5),
                child: _Tag(
                  key: Key('body-${zone.name}'),
                  zone: zone,
                  status: widget.statusOf(zone),
                  hovered: zone == _hovered || zone == _pressed,
                  onTap: () => widget.onTap(zone),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tints each part's pixels by where it stands.
class _TintPainter extends CustomPainter {
  new({required this.scale, required this.tintOf});

  final double scale;
  final Color? Function(BodyZone zone) tintOf;

  /// Each part as runs of pixels (row, first column, length).
  static final Map<BodyZone, List<(int, int, int)>> _runs = () {
    final runs = {
      for (final zone in BodyZone.values) zone: <(int, int, int)>[],
    };
    for (var y = 0; y < bodyArtHeight; y++) {
      var x = 0;
      while (x < bodyArtWidth) {
        final zone = BodyMap.zoneAt(x, y);
        var end = x + 1;
        while (end < bodyArtWidth && BodyMap.zoneAt(end, y) == zone) {
          end++;
        }
        if (zone != null) runs[zone]!.add((y, x, end - x));
        x = end;
      }
    }
    return runs;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    for (final zone in BodyZone.values) {
      final tint = tintOf(zone);
      if (tint == null) continue;
      final paint = Paint()..color = tint.withValues(alpha: 0.55);
      for (final (y, x, length) in _runs[zone]!) {
        canvas.drawRect(
          Rect.fromLTWH(x * scale, y * scale, length * scale, scale),
          paint,
        );
      }
    }
  }

  // Cheap to paint; statuses come from a callback, so always repaint.
  @override
  bool shouldRepaint(_TintPainter oldDelegate) => true;
}

/// A pixel line from each tag to its part, ending in a pin.
class _LeaderPainter extends CustomPainter {
  new({
    required this.scale,
    required this.figureLeft,
    required this.tagEdge,
    required this.live,
  });

  final double scale;
  final double figureLeft;
  final double tagEdge;
  final bool Function(BodyZone zone) live;

  @override
  void paint(Canvas canvas, Size size) {
    for (final MapEntry(key: zone, value: (left, row, (x, y)))
        in BodyMap.tags.entries) {
      final paint = Paint()
        ..color = live(zone) ? Palette.wood : Palette.paperDeep
        ..strokeWidth = kPixel;
      final from = Offset(left ? tagEdge : size.width - tagEdge, row * scale);
      final to = Offset(figureLeft + (x + 0.5) * scale, (y + 0.5) * scale);
      // A pin: a paper square ringed in the line's colour, so it reads as
      // a marker and not a mark on the skin.
      final pin = Rect.fromCenter(
        center: to,
        width: kPixel * 4,
        height: kPixel * 4,
      );
      canvas
        ..drawLine(from, to, paint)
        ..drawRect(pin, paint)
        ..drawRect(pin.deflate(kPixel), Paint()..color = Palette.paperLight);
    }
  }

  @override
  bool shouldRepaint(_LeaderPainter oldDelegate) => true;
}

class _Tag extends StatelessWidget {
  const new({
    required this.zone,
    required this.status,
    required this.hovered,
    required this.onTap,
    super.key,
  });

  final BodyZone zone;
  final OrderStatus status;
  final bool hovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tappable = status == OrderStatus.open;
    final done = status == OrderStatus.ordered;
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
      child: PixelPressable(
        onTap: tappable ? onTap : null,
        builder: (context, {required pressed}) => CustomPaint(
          painter: PixelBoxPainter(
            OrderOption.styleFor(
              tappable && (pressed || hovered) ? OrderStatus.selected : status,
            ),
            pressed: pressed || done,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              Space.s,
              Space.xs + (pressed || done ? kPixel : 0),
              Space.s,
              Space.xs + (pressed || done ? 0 : kPixel),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (done) ...[
                  const PixelIcon('check', scale: 1),
                  const SizedBox(width: Space.xs),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      zone.label.toUpperCase(),
                      style: GameText.labelSmall.copyWith(
                        color: status == OrderStatus.tooLong
                            ? Palette.inkSoft
                            : Palette.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
