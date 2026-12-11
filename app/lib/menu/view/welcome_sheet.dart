import 'package:app/app/brand.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// What the game is, in a few lines: shown once, when a new player first
/// presses Start shift, before the doctor picker and the first-shift tour.
class WelcomeSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Welcome to $kGameName',
    icon: 'medical_cross',
    builder: (_) => const WelcomeSheet(),
  );

  static const String intro =
      'A daily clinical case for doctors, students and anyone who loves a '
      'good diagnosis. Everyone gets the same patient. Take the history, '
      'examine, order tests, and make the call.';

  static const List<(String, String)> points = [
    ('calendar', 'One new patient a day, a few minutes each.'),
    ('stethoscope', 'A fun way to keep your clinical reasoning sharp.'),
    ('trophy', 'Climb the ranks and compare calls with your co-residents.'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('welcome-sheet'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(intro, style: GameText.body.onPaper),
      const SizedBox(height: Space.m),
      for (final (icon, text) in points)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Row(
            children: [
              PixelIcon(icon),
              const SizedBox(width: Space.m),
              Expanded(child: Text(text, style: GameText.body.onPaper)),
            ],
          ),
        ),
      const SizedBox(height: Space.s),
      PixelButton(
        key: const Key('welcome-start'),
        label: 'Let’s go',
        icon: 'medical_cross',
        expand: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
