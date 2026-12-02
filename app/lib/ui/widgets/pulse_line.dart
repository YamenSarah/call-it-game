import 'package:app/ui/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A pixel ECG trace that draws itself from left to right, over and over:
/// the kit's "working on it" indicator and the logo's underline.
class PulseLine extends StatefulWidget {
  const new({
    this.width = 120,
    this.color = Palette.amber,
    this.animate = true,
    super.key,
  });

  final double width;
  final Color color;

  /// Off for goldens and reduced motion: the whole trace is shown.
  final bool animate;

  @override
  State<PulseLine> createState() => _PulseLineState();
}

class _PulseLineState extends State<PulseLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(PulseLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate == oldWidget.animate) return;
    if (widget.animate) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: SizedBox(
      width: widget.width,
      height: 24,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _PulsePainter(
            progress: widget.animate ? _controller.value : 1,
            color: widget.color,
          ),
        ),
      ),
    ),
  );
}

class _PulsePainter extends CustomPainter {
  new({required this.progress, required this.color});

  final double progress;
  final Color color;

  /// Height of the trace above the baseline at each step of one beat, in
  /// art pixels: flat, P wave, QRS spike, T wave, flat.
  static const List<int> beat = [
    0,
    0,
    0,
    0,
    1,
    1,
    0,
    0,
    -1,
    4,
    7,
    -3,
    -1,
    0,
    0,
    1,
    2,
    2,
    1,
    0,
    0,
    0,
    0,
    0, //
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const u = kPixel;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = color;
    final steps = (size.width / u).floor();
    final shown = (steps * progress).ceil();
    final baseline = size.height - 4 * u;
    for (var i = 0; i < shown; i++) {
      final level = beat[i % beat.length];
      final previous = i == 0 ? level : beat[(i - 1) % beat.length];
      // Join each step to the last so steep parts stay one line.
      final top = level > previous ? level : previous;
      final bottom = level > previous ? previous : level;
      canvas.drawRect(
        Rect.fromLTWH(i * u, baseline - top * u, u, (top - bottom + 1) * u),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
