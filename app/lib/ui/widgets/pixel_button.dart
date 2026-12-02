import 'package:app/audio/sound_player.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How loud a [PixelButton] is.
enum PixelButtonKind {
  /// The one thing to do on this screen: amber.
  primary,

  /// Everything else on paper or night: cream.
  secondary,

  /// Quiet actions on the night page: dark.
  quiet,
}

/// The kit's button: a raised pixel key that sinks when pressed. A null
/// [onPressed] disables it.
class PixelButton extends StatefulWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.kind = PixelButtonKind.primary,
    this.icon,
    this.expand = false,
    this.compact = false,
    this.sound = Sfx.tap,
    super.key,
  });

  /// What a press sounds like.
  final Sfx sound;

  final String label;
  final VoidCallback? onPressed;
  final PixelButtonKind kind;

  /// A pixel icon name (see [PixelIcon]) shown before the label.
  final String? icon;

  /// Fill the available width.
  final bool expand;

  /// A shorter button for tight rows; still a 48 px tap target.
  final bool compact;

  /// How far the key is raised, in art pixels.
  static const int depth = 2;

  static PixelBoxStyle styleFor(PixelButtonKind kind, {required bool enabled}) {
    if (!enabled) {
      return const PixelBoxStyle(
        fill: Palette.paperDeep,
        outline: Palette.inkSoft,
        base: Palette.inkSoft,
        depth: depth,
      );
    }
    return switch (kind) {
      PixelButtonKind.primary => const PixelBoxStyle(
        fill: Palette.amber,
        highlight: Palette.amberLight,
        base: Palette.amberDeep,
        depth: depth,
      ),
      PixelButtonKind.secondary => const PixelBoxStyle(
        fill: Palette.paper,
        highlight: Palette.paperLight,
        base: Palette.paperDeep,
        depth: depth,
      ),
      PixelButtonKind.quiet => const PixelBoxStyle(
        fill: Palette.nightLine,
        outline: Palette.nightDeep,
        highlight: Palette.nightHighlight,
        base: Palette.nightSoft,
        depth: depth,
      ),
    };
  }

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _activate() {
    if (!_enabled) return;
    SoundScope.of(context).play(widget.sound);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final style = PixelButton.styleFor(widget.kind, enabled: _enabled);
    final color = !_enabled
        ? Palette.inkSoft
        : widget.kind == PixelButtonKind.quiet
        ? Palette.cream
        : Palette.ink;
    final label = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon case final icon?) ...[
          PixelIcon(icon, scale: 1, opacity: _enabled ? 1 : 0.5),
          const SizedBox(width: Space.s),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GameText.button.copyWith(color: color),
          ),
        ),
      ],
    );
    const lift = PixelButton.depth * kPixel;
    final face = CustomPaint(
      painter: PixelBoxPainter(style, pressed: _pressed && _enabled),
      foregroundPainter: _focused ? _FocusRingPainter() : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.compact ? 40 : 48),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Space.l,
            (_pressed && _enabled ? lift : 0) + Space.s,
            Space.l,
            (_pressed && _enabled ? 0 : lift) + Space.s,
          ),
          child: Center(
            widthFactor: widget.expand ? null : 1,
            heightFactor: 1,
            child: label,
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: _enabled ? _activate : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapCancel: () => _setPressed(false),
          onTapUp: (_) => _setPressed(false),
          onTap: _enabled ? _activate : null,
          // A compact button is drawn 40 high but stays a 48 px target.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: widget.expand ? null : 1,
              heightFactor: 1,
              child: face,
            ),
          ),
        ),
      ),
    );
  }
}

/// A square [PixelButton] holding one icon, for back and close.
class PixelIconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.kind = PixelButtonKind.quiet,
    super.key,
  });

  /// A Material icon; the pixel set has no arrows.
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final PixelButtonKind kind;

  @override
  Widget build(BuildContext context) {
    final style = PixelButton.styleFor(kind, enabled: onPressed != null);
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: tooltip,
        child: PixelPressable(
          onTap: onPressed,
          builder: (context, {required pressed}) => SizedBox.square(
            dimension: 48,
            child: Center(
              child: CustomPaint(
                painter: PixelBoxPainter(style, pressed: pressed),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: pressed ? PixelButton.depth * kPixel : 0,
                      bottom: pressed ? 0 : PixelButton.depth * kPixel,
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: kind == PixelButtonKind.quiet
                          ? Palette.cream
                          : Palette.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  final Paint _paint = Paint()
    ..isAntiAlias = false
    ..style = PaintingStyle.stroke
    ..strokeWidth = kPixel
    ..color = Palette.cream;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect((Offset.zero & size).inflate(kPixel * 1.5), _paint);
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) => false;
}
