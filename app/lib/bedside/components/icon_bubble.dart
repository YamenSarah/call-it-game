import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart';

/// A small cream thought bubble holding one 16x16 pixel icon, with its tail
/// at the bottom centre. Hidden while [icon] is null.
class IconBubble extends PositionComponent {
  new({super.position})
    : super(
        size: Vector2(bubbleSize, bubbleSize + tailSize),
        anchor: Anchor.bottomCenter,
      );

  static const double bubbleSize = 20;
  static const double tailSize = 3;

  // Bedside palette (art/STYLE.md).
  static const Color fill = Color(0xFFFDF8E3);
  static const Color outline = Color(0xFF766759);

  Sprite? _icon;

  Sprite? get icon => _icon;

  /// Shows [value] with a quick pop, or hides the bubble when null.
  set icon(Sprite? value) {
    if (identical(value, _icon)) return;
    _icon = value;
    if (value == null || !isMounted) return;
    children.whereType<ScaleEffect>().forEach(
      (effect) => effect.removeFromParent(),
    );
    scale.setAll(0.5);
    // Fire and forget: the effect runs on its own once mounted.
    // ignore: discarded_futures
    add(
      ScaleEffect.to(
        Vector2.all(1),
        EffectController(duration: 0.2, curve: Curves.easeOutBack),
      ),
    );
  }

  final Paint _fill = Paint()
    ..color = fill
    ..isAntiAlias = false;
  final Paint _outline = Paint()
    ..color = outline
    ..isAntiAlias = false;
  final Paint _iconPaint = Paint()..filterQuality = FilterQuality.none;
  final Vector2 _iconPosition = Vector2.all(2);

  // Pixel-art rounded box: two overlapping rectangles cut the corners.
  static const Rect _outerWide = Rect.fromLTWH(
    1,
    0,
    bubbleSize - 2,
    bubbleSize,
  );
  static const Rect _outerTall = Rect.fromLTWH(
    0,
    1,
    bubbleSize,
    bubbleSize - 2,
  );
  static const Rect _innerWide = Rect.fromLTWH(
    2,
    1,
    bubbleSize - 4,
    bubbleSize - 2,
  );
  static const Rect _innerTall = Rect.fromLTWH(
    1,
    2,
    bubbleSize - 2,
    bubbleSize - 4,
  );
  static const Rect _tailOuter = Rect.fromLTWH(
    bubbleSize / 2 - 2,
    bubbleSize - 1,
    4,
    2,
  );
  static const Rect _tailInner = Rect.fromLTWH(
    bubbleSize / 2 - 1,
    bubbleSize - 1,
    2,
    1,
  );
  static const Rect _tailTip = Rect.fromLTWH(
    bubbleSize / 2 - 1,
    bubbleSize + 1,
    2,
    2,
  );

  @override
  void render(Canvas canvas) {
    final icon = _icon;
    if (icon == null) return;
    canvas
      ..drawRect(_outerWide, _outline)
      ..drawRect(_outerTall, _outline)
      ..drawRect(_tailOuter, _outline)
      ..drawRect(_tailTip, _outline)
      ..drawRect(_innerWide, _fill)
      ..drawRect(_innerTall, _fill)
      ..drawRect(_tailInner, _fill);
    icon.render(canvas, position: _iconPosition, overridePaint: _iconPaint);
  }
}
