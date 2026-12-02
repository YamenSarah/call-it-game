import 'package:app/audio/sound_player.dart';
import 'package:app/ui/tokens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Makes anything in the kit a control: tap or click, Tab to focus it,
/// Enter or Space to activate it, with a pixel focus ring. Every tappable
/// kit widget is built on this, so none is pointer-only.
///
/// [builder] draws the control and is told whether it is held down. The
/// caller wraps it in the `Semantics` that says what the control is.
class PixelPressable extends StatefulWidget {
  const new({
    required this.onTap,
    required this.builder,
    this.sound = Sfx.tap,
    super.key,
  });

  /// Null disables the control: no focus, no cursor, no taps.
  final VoidCallback? onTap;

  /// What a tap sounds like; null for a control that makes its own sound
  /// (a workup card) or none.
  final Sfx? sound;

  /// Builds the control; `pressed` is true while a tap is held on it.
  final Widget Function(BuildContext context, {required bool pressed}) builder;

  @override
  State<PixelPressable> createState() => _PixelPressableState();
}

class _PixelPressableState extends State<PixelPressable> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _activate() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    if (widget.sound case final sound?) SoundScope.of(context).play(sound);
    onTap();
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: _enabled,
    mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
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
      child: CustomPaint(
        foregroundPainter: _focused ? const PixelFocusRing() : null,
        child: widget.builder(context, pressed: _pressed && _enabled),
      ),
    ),
  );
}

/// The focus ring: a cream pixel line just inside the control's edge, so
/// it is never clipped by a panel or a sheet.
class PixelFocusRing extends CustomPainter {
  const new();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      (Offset.zero & size).deflate(kPixel / 2),
      Paint()
        ..isAntiAlias = false
        ..style = PaintingStyle.stroke
        ..strokeWidth = kPixel
        ..color = Palette.cream,
    );
  }

  @override
  bool shouldRepaint(PixelFocusRing oldDelegate) => false;
}
