import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// One page of the tour.
typedef TourPage = ({String icon, String title, String body});

/// The first-shift tour: five short pages on how a case works and the game
/// beyond it (rank and XP, the streak, the locker, leagues). Shown once,
/// before a new player's first opening scene, and again from How to play.
/// Skippable from any page. Expects a [StatsCubit] above it for the
/// player's own rank.
class TourSheet extends StatefulWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Your first shift',
    icon: 'medical_cross',
    builder: (_) => const TourSheet(),
  );

  static const List<TourPage> pages = [
    (
      icon: 'calendar',
      title: 'One patient a day',
      body:
          'Everyone gets the same patient. Take a history, examine and '
          'order tests against a 60-minute clock, then make the call. Fewer '
          'minutes and no wrong calls score higher, but a call made before '
          'the check that settles it is a lucky guess.',
    ),
    (
      icon: 'medal',
      title: 'Climb the ladder',
      body:
          'Every case adds its score as XP. You start as an MS3 and make '
          'Intern at 1,000 XP, then Resident, all the way to Department '
          'Head. Your rank sits in the top corner.',
    ),
    (
      icon: 'flame',
      title: 'Keep your streak',
      body:
          'Finish a case each day to build a shift streak. Clinicians work '
          'odd hours, so one missed day a week is covered by a free '
          'call-out.',
    ),
    (
      icon: 'locker',
      title: 'Fill your locker',
      body:
          'Solve a case in a specialty to stamp it on your card, and earn '
          'achievements like Clean call: the right answer after ordering '
          'only the check that settles it.',
    ),
    (
      icon: 'trophy',
      title: 'Bring your co-residents',
      body:
          'Start a league from the League tab and share the invite link. '
          'Same patient, one leaderboard.',
    ),
  ];

  @override
  State<TourSheet> createState() => _TourSheetState();
}

class _TourSheetState extends State<TourSheet> {
  int _index = 0;

  bool get _last => _index == TourSheet.pages.length - 1;

  void _next() {
    if (_last) {
      Navigator.of(context).pop();
    } else {
      setState(() => _index += 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = TourSheet.pages[_index];
    return Column(
      key: const Key('tour-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A steady height, so the buttons stay put from page to page; a
        // long page on a narrow phone grows instead of clipping.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 196),
          child: Semantics(
            liveRegion: true,
            child: Column(
              key: Key('tour-page-$_index'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PixelIcon(page.icon, scale: 3),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(page.title, style: GameText.title.onPaper),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Text(page.body, style: GameText.body.onPaper),
                if (page.icon == 'medal') ...[
                  const SizedBox(height: Space.s),
                  const _YourRank(),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        _Dots(count: TourSheet.pages.length, index: _index),
        const SizedBox(height: Space.m),
        Row(
          children: [
            if (!_last) ...[
              Expanded(
                child: PixelButton(
                  key: const Key('tour-skip'),
                  label: 'Skip',
                  kind: PixelButtonKind.secondary,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: Space.s),
            ],
            Expanded(
              child: PixelButton(
                key: const Key('tour-next'),
                label: _last ? 'Start your shift' : 'Next',
                expand: true,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "You're an MS3 · 1,000 XP to Intern", from the player's own stats.
class _YourRank extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => BlocBuilder<StatsCubit, StatsState>(
    builder: (context, state) {
      final career = state.stats.career;
      final next = career.next;
      return PixelPanel(
        style: PixelBoxStyle.paperInset,
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s,
          vertical: Space.xs,
        ),
        child: Text(
          next == null
              ? 'You’re ${career.rank.name}.'
              : 'You’re ${career.rank.name} · ${career.xpToNext} XP to '
                    '${next.name}',
          key: const Key('tour-rank'),
          style: GameText.bodySmall.onPaper,
        ),
      );
    },
  );
}

class _Dots extends StatelessWidget {
  const new({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Page ${index + 1} of $count',
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: i == index ? 16 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            color: i == index ? Palette.amberDeep : Palette.paperDeep,
          ),
      ],
    ),
  );
}
