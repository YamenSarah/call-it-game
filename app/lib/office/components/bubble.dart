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

  static const double maxTextWidth = 256;
  static const double charsPerSecond = 38;
  static const double _padX = 10;
  static const double _padY = 6;
  static const double _tail = 8;

  /// Icons are 16 px art shown at twice the size, like the room.
  static const double _iconSize = 32;

  /// One step of the bubble's pixel outline.
  static const double _px = 2;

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

  /// How many characters of [text] are drawn now: all of a sign's from the
  /// start, a speech bubble's as it types.
  int get shownLength => math.max(0, _shown);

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
      _boxWidth = _iconSize + 6 * _px;
      _boxHeight = _iconSize + 6 * _px;
    } else {
      // Size the box for the whole line so it does not grow as it types.
      _painter
        ..text = TextSpan(text: text, style: _style)
        ..layout(maxWidth: maxTextWidth);
      final iconWidth = _icon == null ? 0 : _iconSize + 2 * _px;
      _boxWidth = (_painter.width + iconWidth + 2 * _padX).ceilToDouble();
      _boxHeight = math
          .max(
            _painter.height + 2 * _padY,
            _icon == null ? 0.0 : _iconSize + 4 * _px,
          )
          .ceilToDouble();
      _textTop = ((_boxHeight - _painter.height) / 2).floorToDouble();
      // A sign shows its whole line from the start; speech types it out.
      if (kind == BubbleKind.sign) _shown = text.length;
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
    // Speech types out; a screen or a sign shows its whole line at once, so
    // a repeated alert never flashes half a word.
    if (kind != BubbleKind.speech) return;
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
    final bounce = kind == BubbleKind.emote && _age < 0.18 ? 6.0 : 0.0;
    position.setValues(
      (at.x - _boxWidth / 2)
          .roundToDouble()
          .clamp(4, OfficeGrid.width - _boxWidth - 4)
          .toDouble(),
      math.max(2, (at.y - _boxHeight - _tail + bounce).roundToDouble()),
    );
    _tailX = (((at.x - position.x) / _px).roundToDouble() * _px)
        .clamp(12, _boxWidth - 14)
        .toDouble();
  }

  double _tailX = 0;

  @override
  void render(Canvas canvas) {
    final w = _boxWidth;
    final h = _boxHeight;
    const p = _px;
    // Outline with one step cut from each corner, then the fill.
    canvas
      ..drawRect(Rect.fromLTWH(p, 0, w - 2 * p, h), _line)
      ..drawRect(Rect.fromLTWH(0, p, w, h - 2 * p), _line)
      ..drawRect(Rect.fromLTWH(2 * p, p, w - 4 * p, h - 2 * p), _fill)
      ..drawRect(Rect.fromLTWH(p, 2 * p, w - 2 * p, h - 4 * p), _fill);
    if (kind != BubbleKind.sign) {
      // A stepped tail pointing down at the speaker.
      final x = _tailX;
      canvas
        ..drawRect(Rect.fromLTWH(x - 2 * p, h - p, 5 * p, 2 * p), _line)
        ..drawRect(Rect.fromLTWH(x - p, h + p, 3 * p, p), _line)
        ..drawRect(Rect.fromLTWH(x, h + 2 * p, p, p), _line)
        ..drawRect(Rect.fromLTWH(x - p, h - 2 * p, 3 * p, 2 * p), _fill)
        ..drawRect(Rect.fromLTWH(x, h, p, p), _fill);
    }
    final icon = _icon;
    if (kind == BubbleKind.emote) {
      icon?.renderRect(
        canvas,
        const Rect.fromLTWH(3 * p, 3 * p, _iconSize, _iconSize),
        overridePaint: _iconPaint,
      );
      return;
    }
    var textX = _padX;
    if (icon != null) {
      icon.renderRect(
        canvas,
        Rect.fromLTWH(3 * p, (h - _iconSize) / 2, _iconSize, _iconSize),
        overridePaint: _iconPaint,
      );
      textX += _iconSize + 2 * p;
    }
    if (_shown > 0) {
      // The pixel font sits on whole art pixels.
      _painter.paint(canvas, Offset(textX, _textTop));
    }
  }
}
