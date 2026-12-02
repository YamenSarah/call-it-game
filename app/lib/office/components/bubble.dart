import 'dart:math' as math;
import 'dart:ui';

import 'package:app/office/models/office_grid.dart';
import 'package:app/office/office_game.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart'
    show TextAlign, TextDirection, TextPainter, TextSpan, TextStyle;

/// What a [Bubble] looks like.
enum BubbleKind {
  /// A character talking: paper with a tail.
  speech,

  /// A device talking (pager, PC, coffee machine): a dark screen.
  sign,

  /// A feeling: one icon in a small round bubble.
  emote,
}

/// A bubble over a character or a piece of furniture in the office: a line
/// of speech that types itself out, a device message, or an icon. It follows
/// whatever [anchorAt] points at and removes itself after [seconds].
class Bubble extends PositionComponent with HasGameReference<OfficeGame> {
  new({
    required this.kind,
    required this.anchorAt,
    required this.seconds,
    this.owner,
    this.text = '',
    this.icon,
  }) : super(priority: OfficeGame.bubblePriority);

  final BubbleKind kind;

  /// The point the bubble's tail touches, in art pixels: a head, a prop.
  final Vector2 Function() anchorAt;
  final double seconds;

  /// Who or what the bubble belongs to. A new bubble replaces the owner's
  /// old one, so two never stack on one head.
  final Object? owner;
  final String text;

  /// A pixel icon: the whole bubble for an emote, a prefix for a sign.
  final String? icon;

  static const double maxTextWidth = 128;
  static const double charsPerSecond = 38;
  static const double _padX = 5;
  static const double _padY = 3;
  static const double _tail = 4;

  final Paint _fill = Paint()..isAntiAlias = false;
  final Paint _line = Paint()..isAntiAlias = false;
  final Paint _iconPaint = Paint()..filterQuality = FilterQuality.none;
  late final TextStyle _style;
  final TextPainter _painter = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.left,
  );
  Sprite? _icon;
  double _age = 0;
  int _shown = -1;
  double _boxWidth = 0;
  double _boxHeight = 0;
  double _textTop = 0;

  /// Time left before the bubble goes.
  double get remaining => seconds - _age;

  @override
  // Not async, so a bubble never holds up what is added after it.
  void onLoad() {
    final sign = kind == BubbleKind.sign;
    _fill.color = sign ? Palette.screen : Palette.paper;
    _line.color = Palette.outline;
    _style = GameText.bubble.copyWith(
      color: sign ? Palette.screenText : Palette.ink,
    );
    final icon = this.icon;
    if (icon != null) _icon = Sprite(game.images.fromCache('icons/$icon.png'));
    if (kind == BubbleKind.emote) {
      _boxWidth = 22;
      _boxHeight = 22;
    } else {
      // Size the box for the whole line so it does not grow as it types.
      _painter
        ..text = TextSpan(text: text, style: _style)
        ..layout(maxWidth: maxTextWidth);
      final iconWidth = _icon == null ? 0 : 18;
      _boxWidth = (_painter.width + iconWidth + 2 * _padX).ceilToDouble();
      _boxHeight = math
          .max(_painter.height + 2 * _padY, _icon == null ? 0.0 : 20.0)
          .ceilToDouble();
      _textTop = ((_boxHeight - _painter.height) / 2).floorToDouble();
    }
    size.setValues(_boxWidth, _boxHeight + _tail);
    _follow();
  }

  @override
  void update(double dt) {
    _age += dt;
    if (_age >= seconds) {
      removeFromParent();
      return;
    }
    _follow();
    if (kind == BubbleKind.emote) return;
    final shown = math.min(text.length, (_age * charsPerSecond).ceil());
    if (shown != _shown) {
      _shown = shown;
      _painter
        ..text = TextSpan(text: text.substring(0, shown), style: _style)
        ..layout(maxWidth: maxTextWidth);
    }
  }

  /// Sits the bubble above its anchor, inside the canvas. An emote pops up
  /// with a small bounce.
  void _follow() {
    final at = anchorAt();
    final bounce = kind == BubbleKind.emote && _age < 0.18 ? 3.0 : 0.0;
    position.setValues(
      (at.x - _boxWidth / 2)
          .roundToDouble()
          .clamp(2, OfficeGrid.width - _boxWidth - 2)
          .toDouble(),
      math.max(1, (at.y - _boxHeight - _tail + bounce).roundToDouble()),
    );
    _tailX = (at.x - position.x)
        .roundToDouble()
        .clamp(6, _boxWidth - 7)
        .toDouble();
  }

  double _tailX = 0;

  @override
  void render(Canvas canvas) {
    final w = _boxWidth;
    final h = _boxHeight;
    // Outline with one pixel cut from each corner, then the fill.
    canvas
      ..drawRect(Rect.fromLTWH(1, 0, w - 2, h), _line)
      ..drawRect(Rect.fromLTWH(0, 1, w, h - 2), _line)
      ..drawRect(Rect.fromLTWH(2, 1, w - 4, h - 2), _fill)
      ..drawRect(Rect.fromLTWH(1, 2, w - 2, h - 4), _fill);
    if (kind != BubbleKind.sign) {
      // A stepped tail pointing down at the speaker.
      canvas
        ..drawRect(Rect.fromLTWH(_tailX - 2, h - 1, 5, 2), _line)
        ..drawRect(Rect.fromLTWH(_tailX - 1, h + 1, 3, 1), _line)
        ..drawRect(Rect.fromLTWH(_tailX, h + 2, 1, 1), _line)
        ..drawRect(Rect.fromLTWH(_tailX - 1, h - 2, 3, 2), _fill)
        ..drawRect(Rect.fromLTWH(_tailX, h, 1, 1), _fill);
    }
    final icon = _icon;
    if (kind == BubbleKind.emote) {
      icon?.renderRect(
        canvas,
        const Rect.fromLTWH(3, 3, 16, 16),
        overridePaint: _iconPaint,
      );
      return;
    }
    var textX = _padX;
    if (icon != null) {
      icon.renderRect(
        canvas,
        Rect.fromLTWH(3, (h - 16) / 2, 16, 16),
        overridePaint: _iconPaint,
      );
      textX += 18;
    }
    if (_shown > 0) {
      // The pixel font sits on whole art pixels.
      _painter.paint(canvas, Offset(textX, _textTop));
    }
  }
}
