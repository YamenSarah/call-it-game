import 'package:app/career/models/career.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// Rank, XP and how far to the next rank. The top of the stats sheet, and
/// the debrief's "what this case earned" card when [xpGained] is given.
class CareerPanel extends StatelessWidget {
  const new({
    required this.career,
    this.xpGained,
    this.rankUp = false,
    super.key,
  });

  final Career career;

  /// XP the case just added; shown as "+80 XP" on the debrief.
  final int? xpGained;

  /// Shows the promotion instead of the plain rank line.
  final bool rankUp;

  /// "360 XP to Intern", or a line for the top of the ladder.
  static String nextLine(Career career) => switch (career.next) {
    final next? => '${_thousands(career.xpToNext)} XP to ${next.name}',
    null => 'Top of the ladder',
  };

  static String _thousands(int value) => value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );

  @override
  Widget build(BuildContext context) => PixelPanel(
    key: const Key('career-panel'),
    style: rankUp ? PixelBoxStyle.warning : PixelBoxStyle.paper,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PixelIcon(rankUp ? 'sparkle' : 'medal'),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rankUp ? 'PROMOTED' : 'RANK',
                    style: GameText.label.onPaperSoft,
                  ),
                  Text(
                    career.rank.name,
                    key: const Key('career-rank'),
                    style: GameText.title.onPaper,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  xpGained == null
                      ? _thousands(career.xp)
                      : '+${_thousands(xpGained!)}',
                  key: const Key('career-xp'),
                  style: GameText.number.onPaper,
                ),
                Text(
                  xpGained == null ? 'XP' : 'XP EARNED',
                  style: GameText.label.onPaperSoft,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        XpMeter(progress: career.progress, caption: nextLine(career)),
      ],
    ),
  );
}
