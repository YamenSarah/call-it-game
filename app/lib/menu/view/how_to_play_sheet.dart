import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// The rules in four lines (GDD "One case"). Opens from the title menu and
/// the office's tab bar.
class HowToPlaySheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'How to play',
    icon: 'book',
    builder: (_) => const HowToPlaySheet(),
  );

  static const List<(String, String, String)> steps = [
    (
      'calendar',
      'One patient a day',
      'Everyone gets the same case. It starts with a complaint and vitals.',
    ),
    (
      'card_back',
      'Work them up',
      'Play a card to see its finding: history, exam, labs, imaging or a '
          'test. Each one costs a token.',
    ),
    (
      'heart_full',
      'Make the call',
      'Type your diagnosis and call it. A wrong call costs a heart, and '
          'you have three. A close call just asks you to be more specific.',
    ),
    (
      'star',
      'Call it early',
      'Fewer cards and fewer misses score higher. Then read the pearl and '
          'share your grid.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('how-to-play'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (icon, title, body) in steps)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelIcon(icon),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GameText.heading.onPaper),
                    const SizedBox(height: 2),
                    Text(body, style: GameText.body.onPaper),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
