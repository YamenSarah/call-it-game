import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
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
