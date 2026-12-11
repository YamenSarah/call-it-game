import 'package:app/avatar/models/doctor.dart';
import 'package:material_ui/material_ui.dart';

/// The picked doctor at full height, facing the player: a wave hello, then
/// standing and breathing for a moment, over and over. It starts again from
/// the wave whenever [doctor] changes. Under reduced motion they just stand.
///
/// Plays the strip `tool/office/characters.py` writes to
/// [Doctor.previewAsset]: [waveFrames] frames of the wave, then
/// [breathFrames] of the breath, each [cell] art pixels.
class DoctorPreview extends StatefulWidget {
  const new({required this.doctor, this.scale = 2, super.key});

  final Doctor doctor;

  /// Screen pixels per art pixel.
  final int scale;

  static const Size cell = Size(88, 112);
  static const int waveFrames = 8;
  static const int breathFrames = 4;
  static const double waveFps = 8;
  static const double breathFps = 1.6;

  /// Breaths between waves.
  static const int breaths = 2;

  /// One wave (8 frames at 8 fps) and the breaths after it (2 x 4 frames
  /// at 1.6 fps).
  static const Duration cycle = Duration(seconds: 6);

  /// The strip frame shown [elapsed] into a [cycle].
  static int frameAt(Duration elapsed) {
    final seconds =
        (elapsed.inMicroseconds % cycle.inMicroseconds) /
        Duration.microsecondsPerSecond;
    const wave = waveFrames / waveFps;
    if (seconds < wave) return (seconds * waveFps).floor();
    final breath = ((seconds - wave) * breathFps).floor() % breathFrames;
    return waveFrames + breath;
  }

  /// The standing frame, for reduced motion.
  static const int standFrame = waveFrames;

  @override
  State<DoctorPreview> createState() => _DoctorPreviewState();
}

class _DoctorPreviewState extends State<DoctorPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: DoctorPreview.cycle,
  );

  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void didUpdateWidget(DoctorPreview old) {
    super.didUpdateWidget(old);
    if (old.doctor != widget.doctor && !_still) {
      _clock
        ..value = 0
        ..repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale.toDouble();
    final cell = DoctorPreview.cell * scale;
    const frames = DoctorPreview.waveFrames + DoctorPreview.breathFrames;
    final strip = Image.asset(
      widget.doctor.previewAsset,
      width: cell.width * frames,
      height: cell.height,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
    return Semantics(
      label: widget.doctor.description,
      image: true,
      child: SizedBox.fromSize(
        size: cell,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, child) {
              final frame = _still
                  ? DoctorPreview.standFrame
                  : DoctorPreview.frameAt(DoctorPreview.cycle * _clock.value);
              return OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(-frame * cell.width, 0),
                  child: child,
                ),
              );
            },
            child: strip,
          ),
        ),
      ),
    );
  }
}
