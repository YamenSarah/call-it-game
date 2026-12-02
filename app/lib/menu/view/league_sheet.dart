import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Leagues are not built yet: this says what is coming instead of leaving
/// a dead button.
class LeagueSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'League',
    icon: 'trophy',
    builder: (_) => const LeagueSheet(),
  );

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('league-sheet'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelPanel(
        style: PixelBoxStyle.sage,
        child: Row(
          children: [
            const PixelIcon('medal', scale: 3),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Opening soon', style: GameText.title.onPaper),
                  Text(
                    'The board is still being pinned up.',
                    style: GameText.bodySmall.onPaperSoft,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: Space.m),
      Text(
        'Weekly leagues with your co-residents and live case races are on '
        'the way. Your daily scores already count toward your streak and '
        'stats.',
        style: GameText.body.onPaper,
      ),
    ],
  );
}
