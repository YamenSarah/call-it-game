import 'package:app/career/models/locker.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The player's locker: the specialty stamp card and the achievements.
/// Opens from the office's tab bar. Expects a [StatsCubit] above it; the
/// server counts everything.
class LockerSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Your locker',
    icon: 'locker',
    builder: (_) => const LockerSheet(),
  );

  /// An icon for each stamp; unknown ids get a medal.
  static const Map<String, String> stampIcons = {
    'emergency': 'alarm',
    'internal': 'stethoscope',
    'cardiology': 'heart',
    'pulmonology': 'lungs',
    'gastro': 'stomach',
    'endocrine': 'test_tube',
    'neurology': 'brain',
    'infectious': 'fever',
    'surgery': 'cross',
    'obgyn': 'heart_full',
    'pediatrics': 'happy',
    'psychiatry': 'speech',
  };

  @override
  Widget build(BuildContext context) => BlocBuilder<StatsCubit, StatsState>(
    builder: (context, state) {
      final locker = state.stats.locker;
      return Column(
        key: const Key('locker-sheet'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.status == StatsStatus.failure)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: Text(
                'Couldn’t reach the server. This may be out of date.',
                style: GameText.bodySmall.onPaperSoft,
              ),
            ),
          _Heading(
            'SPECIALTY STAMPS',
            count: '${locker.stampsEarned}/${locker.stamps.length}',
          ),
          const SizedBox(height: Space.xs),
          Text(
            'Solve a case in a specialty to stamp it.',
            style: GameText.bodySmall.onPaperSoft,
          ),
          const SizedBox(height: Space.s),
          _StampGrid(stamps: locker.stamps),
          const SizedBox(height: Space.l),
          _Heading(
            'ACHIEVEMENTS',
            count: '${locker.achievementsEarned}/${locker.achievements.length}',
          ),
          const SizedBox(height: Space.s),
          for (final achievement in locker.achievements)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: _AchievementRow(achievement: achievement),
            ),
        ],
      );
    },
  );
}

class _Heading extends StatelessWidget {
  const new(this.text, {required this.count});

  final String text;
  final String count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: GameText.label.onPaperSoft)),
      Text(count, style: GameText.numberSmall.onPaper),
    ],
  );
}

class _StampGrid extends StatelessWidget {
  const new({required this.stamps});

  final List<Stamp> stamps;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Four across on a phone, six on a wide sheet.
      final columns = constraints.maxWidth >= 520 ? 6 : 4;
      final width = (constraints.maxWidth - (columns - 1) * Space.s) / columns;
      return Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final stamp in stamps)
            SizedBox(
              width: width,
              child: _StampTile(stamp: stamp),
            ),
        ],
      );
    },
  );
}

class _StampTile extends StatelessWidget {
  const new({required this.stamp});

  final Stamp stamp;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${stamp.name}: ${stamp.earned ? 'stamped' : 'not yet'}',
    excludeSemantics: true,
    child: PixelPanel(
      key: Key('stamp-${stamp.id}'),
      style: stamp.earned ? PixelBoxStyle.sage : PixelBoxStyle.paperInset,
      padding: const EdgeInsets.symmetric(
        vertical: Space.s,
        horizontal: Space.xs,
      ),
      child: Column(
        children: [
          PixelIcon(
            LockerSheet.stampIcons[stamp.id] ?? 'medal',
            opacity: stamp.earned ? 1 : 0.25,
          ),
          const SizedBox(height: Space.xs),
          // One line, shrunk rather than broken mid-word on a narrow phone.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              stamp.name,
              maxLines: 1,
              style: stamp.earned
                  ? GameText.bodySmall.onPaper
                  : GameText.bodySmall.onPaperSoft,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AchievementRow extends StatelessWidget {
  const new({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) => PixelPanel(
    key: Key('achievement-${achievement.id}'),
    style: achievement.earned ? PixelBoxStyle.warning : PixelBoxStyle.paper,
    padding: const EdgeInsets.all(Space.s),
    child: Row(
      children: [
        PixelIcon(achievement.earned ? 'medal' : 'lock'),
        const SizedBox(width: Space.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(achievement.name, style: GameText.heading.onPaper),
              Text(achievement.goal, style: GameText.bodySmall.onPaperSoft),
              if (!achievement.earned && achievement.target > 1) ...[
                const SizedBox(height: Space.xs),
                XpMeter(
                  progress: achievement.progress / achievement.target,
                  semanticLabel:
                      '${achievement.progress} of ${achievement.target}',
                  height: 10,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: Space.s),
        Text(
          achievement.earned
              ? 'Done'
              : '${achievement.progress}/${achievement.target}',
          style: GameText.numberSmall.onPaper,
        ),
      ],
    ),
  );
}
