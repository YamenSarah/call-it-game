import 'package:app/career/view/career_panel.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/models/player_stats.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The player's locker: streak, cases played and how they went. Opens from
/// the office's tab bar. Expects a [StatsCubit] above it.
class StatsSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Your stats',
    icon: 'stats',
    builder: (_) => const StatsSheet(),
  );

  /// The result labels in the order the debrief ranks them.
  static const List<String> labelOrder = [
    'Sharp call',
    'Solid workup',
    'Got there',
    'Lucky guess',
    'Transferred',
  ];

  @override
  Widget build(BuildContext context) => BlocBuilder<StatsCubit, StatsState>(
    builder: (context, state) {
      final stats = state.stats;
      if (state.status == StatsStatus.loading && stats.played == 0) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xl),
          child: Center(
            child: PulseLine(
              color: Palette.amberDeep,
              animate: !MediaQuery.disableAnimationsOf(context),
            ),
          ),
        );
      }
      return Column(
        key: const Key('stats-sheet'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.status == StatsStatus.failure)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: Text(
                'Couldn’t reach the server. These may be out of date.',
                style: GameText.bodySmall.onPaperSoft,
              ),
            ),
          CareerPanel(career: stats.career),
          const SizedBox(height: Space.m),
          _StreakRow(stats: stats),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(
                child: _StatTile(label: 'Played', value: '${stats.played}'),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: _StatTile(
                  label: 'Solved',
                  value: stats.played == 0 ? '-' : '${stats.solveRate}%',
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: _StatTile(
                  label: 'Avg score',
                  value: stats.played == 0 ? '-' : '${stats.averageScore}',
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          if (stats.played == 0)
            Text(
              'Finish today’s case and your results show up here.',
              style: GameText.body.onPaperSoft,
            )
          else ...[
            Text('HOW YOUR CASES WENT', style: GameText.label.onPaperSoft),
            const SizedBox(height: Space.s),
            for (final label in labelOrder)
              _LabelBar(
                label: label,
                count: stats.labels[label] ?? 0,
                total: stats.played,
              ),
          ],
        ],
      );
    },
  );
}

class _StreakRow extends StatelessWidget {
  const new({required this.stats});

  final PlayerStats stats;

  @override
  Widget build(BuildContext context) {
    final days = stats.currentStreak;
    return PixelPanel(
      style: PixelBoxStyle.warning,
      child: Row(
        children: [
          const PixelIcon('flame', scale: 3),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$days', style: GameText.numberLarge),
                      const TextSpan(text: '-shift streak'),
                    ],
                  ),
                  key: const Key('stats-streak'),
                  style: GameText.title.onPaper,
                ),
                Text(
                  'Best ${stats.bestStreak} · Call-out '
                  '${stats.callOutAvailable ? 'ready' : 'used'} this week',
                  style: GameText.bodySmall.onPaperSoft,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => PixelPanel(
    style: PixelBoxStyle.paperInset,
    padding: const EdgeInsets.symmetric(
      vertical: Space.s,
      horizontal: Space.xs,
    ),
    child: Column(
      children: [
        Text(value, style: GameText.number.onPaper),
        const SizedBox(height: Space.xs),
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GameText.label.onPaperSoft,
        ),
      ],
    ),
  );
}

class _LabelBar extends StatelessWidget {
  const new({required this.label, required this.count, required this.total});

  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.s),
    child: Row(
      children: [
        SizedBox(
          width: 104,
          child: Text(label, style: GameText.bodySmall.onPaper),
        ),
        Expanded(
          child: SizedBox(
            height: 14,
            child: CustomPaint(
              painter: PixelBoxPainter(PixelBoxStyle.paperInset),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: total == 0 ? 0 : count / total,
                child: Padding(
                  padding: const EdgeInsets.all(kPixel),
                  child: ColoredBox(
                    color: label == 'Transferred'
                        ? Palette.teal
                        : Palette.amberDeep,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$count',
            textAlign: TextAlign.right,
            style: GameText.numberSmall.onPaper,
          ),
        ),
      ],
    ),
  );
}
