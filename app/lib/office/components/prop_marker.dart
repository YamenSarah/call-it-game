import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

/// A small amber arrow bobbing over a prop: "today's case is here".
class PropMarker extends PositionComponent {
  new({super.position})
    // Drawn as a 7x6 pixel arrow at 2x so it reads at phone size.
    : super(
        size: Vector2(7, 6),
        scale: Vector2.all(2),
        anchor: Anchor.bottomCenter,
      );

  // Office palette (art/STYLE.md): amber fill, dark brown outline.
  final Paint _fill = Paint()
    ..color = const Color(0xFFF9C96A)
    ..isAntiAlias = false;
  final Paint _outline = Paint()
    ..color = const Color(0xFF63352E)
    ..isAntiAlias = false;
  final Vector2 _base = Vector2.zero();
  double _clock = 0;

  // A 7x6 pixel arrow: outline rows, then the amber inside.
  static const List<Rect> _outlineRects = [
    Rect.fromLTWH(0, 0, 7, 1),
    Rect.fromLTWH(0, 1, 1, 2),
    Rect.fromLTWH(6, 1, 1, 2),
    Rect.fromLTWH(1, 3, 1, 1),
    Rect.fromLTWH(5, 3, 1, 1),
    Rect.fromLTWH(2, 4, 1, 1),
    Rect.fromLTWH(4, 4, 1, 1),
    Rect.fromLTWH(3, 5, 1, 1),
  ];
  static const List<Rect> _fillRects = [
    Rect.fromLTWH(1, 1, 5, 2),
    Rect.fromLTWH(2, 3, 3, 1),
    Rect.fromLTWH(3, 4, 1, 1),
  ];

  @override
  Future<void> onLoad() async {
    // Once only: update moves position.y, so a later remount must not
    // re-read it.
    _base.setFrom(position);
  }

  @override
  void update(double dt) {
    _clock += dt;
    // Two whole-pixel steps keep the art crisp.
    position.y = _base.y + (math.sin(_clock * 4) > 0 ? 0 : 2);
  }

  @override
  void render(Canvas canvas) {
    for (final rect in _outlineRects) {
      canvas.drawRect(rect, _outline);
    }
    for (final rect in _fillRects) {
      canvas.drawRect(rect, _fill);
    }
  }
}
