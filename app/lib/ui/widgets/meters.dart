import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// Hearts left, as pixel hearts: lost ones fade out.
class HeartMeter extends StatelessWidget {
  const new({required this.hearts, required this.max, super.key});

  final int hearts;
  final int max;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$hearts of $max hearts left',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: PixelIcon('heart_full', opacity: i < hearts ? 1 : 0.22),
          ),
      ],
    ),
  );
}

/// Workup tokens left: a coin and a count.
class TokenMeter extends StatelessWidget {
  const new({required this.tokens, super.key});

  final int tokens;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$tokens ${tokens == 1 ? 'token' : 'tokens'} left',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PixelIcon('token'),
        const SizedBox(width: Space.xs),
        Text('×$tokens', style: GameText.number.onNight),
      ],
    ),
  );
}

/// Progress through the current rank (or toward any goal): a pixel bar
/// filled with amber, and optionally a caption under it ("640 XP to
/// Intern").
class XpMeter extends StatelessWidget {
  const new({
    required this.progress,
    this.caption,
    this.semanticLabel,
    this.onNight = false,
    this.height = 14,
    super.key,
  });

  /// 0 to 1.
  final double progress;
  final String? caption;

  /// What a screen reader says without a [caption]; defaults to progress
  /// toward the next rank.
  final String? semanticLabel;

  /// A dark inset for night panels.
  final bool onNight;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fraction = progress.clamp(0.0, 1.0);
    final bar = SizedBox(
      height: height,
      child: CustomPaint(
        painter: PixelBoxPainter(
          onNight ? PixelBoxStyle.night : PixelBoxStyle.paperInset,
        ),
        child: Padding(
          padding: const EdgeInsets.all(kPixel),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fraction,
            child: const ColoredBox(color: Palette.amber),
          ),
        ),
      ),
    );
    return Semantics(
      label:
          caption ??
          semanticLabel ??
          '${(fraction * 100).round()}% to the next rank',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bar,
          if (caption case final caption?) ...[
            const SizedBox(height: Space.xs),
            Text(
              caption,
              style: onNight
                  ? GameText.bodySmall.onNightSoft
                  : GameText.bodySmall.onPaperSoft,
            ),
          ],
        ],
      ),
    );
  }
}

/// Workup minutes left on the clock: a clock and a count.
class ClockMeter extends StatelessWidget {
  const new({required this.minutes, super.key});

  final int minutes;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$minutes ${minutes == 1 ? 'minute' : 'minutes'} left',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PixelIcon('clock'),
        const SizedBox(width: Space.xs),
        Text('$minutes min', style: GameText.number.onNight),
      ],
    ),
  );
}
