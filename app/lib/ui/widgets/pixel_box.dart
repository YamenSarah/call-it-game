import 'package:app/ui/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Colours of one pixel-art box: a dark outline with stepped corners, a
/// fill, a highlight along the top and a shade along the bottom. With
/// [depth] the box stands on a base that many art pixels tall, like a key
/// on a keyboard.
@immutable
class PixelBoxStyle {
  const new({
    required this.fill,
    this.outline = Palette.outline,
    this.highlight,
    this.shade,
    this.base,
    this.depth = 0,
  });

  final Color fill;
  final Color outline;
  final Color? highlight;
  final Color? shade;

  /// The colour of the base under a raised box.
  final Color? base;

  /// How many art pixels the box is raised off its base.
  final int depth;

  /// Charts, cards and sheets.
  static const PixelBoxStyle paper = PixelBoxStyle(
    fill: Palette.paper,
    highlight: Palette.paperLight,
    shade: Palette.paperShade,
  );

  /// A paper panel inside a paper panel.
  static const PixelBoxStyle paperInset = PixelBoxStyle(
    fill: Palette.paperShade,
    outline: Palette.inkSoft,
    shade: Palette.paperDeep,
  );

  /// Panels that sit on the night page without shouting.
  static const PixelBoxStyle night = PixelBoxStyle(
    fill: Palette.nightSoft,
    outline: Palette.nightDeep,
    highlight: Palette.nightLine,
  );

  /// Title bars and the tab bar.
  static const PixelBoxStyle wood = PixelBoxStyle(
    fill: Palette.wood,
    highlight: Palette.woodLight,
    shade: Palette.woodDark,
  );

  static const PixelBoxStyle sage = PixelBoxStyle(
    fill: Palette.sageLight,
    highlight: Color(0xFFD9E4C0),
    shade: Palette.sage,
  );

  static const PixelBoxStyle warning = PixelBoxStyle(
    fill: Color(0xFFFFE0A3),
    highlight: Color(0xFFFFF0CC),
    shade: Palette.amber,
  );

  static const PixelBoxStyle danger = PixelBoxStyle(
    fill: Color(0xFFF7C4B4),
    highlight: Color(0xFFFCDDD2),
    shade: Palette.redLight,
  );

  @override
  bool operator ==(Object other) =>
      other is PixelBoxStyle &&
      other.fill == fill &&
      other.outline == outline &&
      other.highlight == highlight &&
      other.shade == shade &&
      other.base == base &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(fill, outline, highlight, shade, base, depth);
}

/// Paints a [PixelBoxStyle]. Everything is whole art pixels ([kPixel]) with
/// anti-aliasing off, so edges stay crisp at any size.
class PixelBoxPainter extends CustomPainter {
  new(this.style, {this.pressed = false});

  final PixelBoxStyle style;

  /// A raised box pushed down onto its base.
  final bool pressed;

  final Paint _paint = Paint()..isAntiAlias = false;

  /// The space the outline (and the base of a raised box) takes on each
  /// side, so content can be padded clear of it.
  static EdgeInsets insets(PixelBoxStyle style) => EdgeInsets.fromLTRB(
    kPixel * 2,
    kPixel * 2,
    kPixel * 2,
    kPixel * (2 + style.depth),
  );

  @override
  void paint(Canvas canvas, Size size) {
    const u = kPixel;
    final lift = style.depth * u;
    if (lift > 0) {
      // The base: the full box, outline then base colour.
      _stepped(canvas, Offset.zero & size, style.outline);
      _stepped(
        canvas,
        (Offset.zero & size).deflate(u),
        style.base ?? style.outline,
      );
    }
    final top = pressed ? lift : 0.0;
    final body = Rect.fromLTWH(0, top, size.width, size.height - lift);
    _stepped(canvas, body, style.outline);
    final inner = body.deflate(u);
    _stepped(canvas, inner, style.fill);
    final highlight = style.highlight;
    if (highlight != null) {
      _paint.color = highlight;
      canvas.drawRect(
        Rect.fromLTWH(inner.left + u, inner.top, inner.width - 2 * u, u),
        _paint,
      );
    }
    final shade = style.shade;
    if (shade != null) {
      _paint.color = shade;
      canvas.drawRect(
        Rect.fromLTWH(inner.left + u, inner.bottom - u, inner.width - 2 * u, u),
        _paint,
      );
    }
  }

  /// A rectangle with one art pixel cut from each corner.
  void _stepped(Canvas canvas, Rect rect, Color color) {
    const u = kPixel;
    _paint.color = color;
    canvas
      ..drawRect(
        Rect.fromLTRB(rect.left + u, rect.top, rect.right - u, rect.bottom),
        _paint,
      )
      ..drawRect(
        Rect.fromLTRB(rect.left, rect.top + u, rect.right, rect.bottom - u),
        _paint,
      );
  }

  @override
  bool shouldRepaint(PixelBoxPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.pressed != pressed;
}

/// A pixel-art panel around [child]: the kit's card, sheet and bubble
/// surface.
class PixelPanel extends StatelessWidget {
  const new({
    required this.child,
    this.style = PixelBoxStyle.paper,
    this.padding = const EdgeInsets.all(Space.m),
    super.key,
  });

  final Widget child;
  final PixelBoxStyle style;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: PixelBoxPainter(style),
    child: Padding(
      padding: PixelBoxPainter.insets(style),
      child: Padding(padding: padding, child: child),
    ),
  );
}
