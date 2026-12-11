import 'dart:async';

import 'package:app/career/models/locker.dart';
import 'package:app/career/view/career_panel.dart';
import 'package:app/career/view/locker_sheet.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/share/share_grid.dart';
import 'package:app/ui/share/native_share.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_toast.dart';
import 'package:material_ui/material_ui.dart';

/// The end of the case: result label, diagnosis, score and hearts lost,
/// the share grid with a share button (kept high, it is the growth loop),
/// XP earned and the rank (or a promotion), new stamps and achievements,
/// then the teaching pearl.
class DebriefPanel extends StatelessWidget {
  const new({required this.state, this.today, super.key});

  final CaseState state;

  /// The date printed in the copied share text. Defaults to now; tests pin it.
  final DateTime? today;

  static String heartsLine(CaseState state) {
    final lost = state.heartsLost;
    final hearts = switch (lost) {
      0 => 'No hearts lost',
      1 => 'Lost 1 heart',
      _ => 'Lost $lost hearts',
    };
    final near = state.nearMisses;
    if (near == 0) return hearts;
    return '$hearts · $near near ${near == 1 ? 'miss' : 'misses'}';
  }

  /// Which card settled the case, or that the call came before it. Null
  /// when the server sent no deciding checks.
  static String? decidingLine(Debrief debrief) {
    if (debrief.decidingChecks.isEmpty) return null;
    final checks = debrief.decidingChecks.join(' or ');
    return debrief.luckyGuess
        ? 'Called before the deciding check ($checks): a quarter of the points'
        : 'Deciding check: $checks';
  }

  /// Pick mode: how long the workup took, what it left open and what it
  /// didn't need. Empty in flip mode.
  static List<String> workupLines(Debrief debrief, {int? budget}) => [
    if (debrief.minutes case final minutes?)
      if (budget == null || budget == 0)
        'Workup: $minutes min'
      else
        'Workup: $minutes of $budget min',
    if (debrief.notRuledOut.isNotEmpty)
      "Didn't rule out: ${debrief.notRuledOut.join(', ')}",
    if (debrief.notNeeded.isNotEmpty)
      'Not needed: ${debrief.notNeeded.join(', ')}',
  ];

  @override
  Widget build(BuildContext context) {
    final debrief = state.debrief;
    if (debrief == null) {
      return Center(
        child: Text(
          'Transferred. Better luck tomorrow.',
          style: GameText.body.onNight,
        ),
      );
    }
    final transferred = debrief.label == 'Transferred';
    final deciding = decidingLine(debrief);
    return ListView(
      key: const Key('debrief'),
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.m),
      children: [
        // What the patient came in with, which the workup chart showed
        // until the debrief took its place.
        if (state.caseView case final caseView?)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, Space.s),
            child: Text(
              caseView.chiefComplaint,
              key: const Key('debrief-complaint'),
              style: GameText.body.onNight,
            ),
          ),
        PixelPanel(
          style: transferred ? PixelBoxStyle.paper : PixelBoxStyle.sage,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debrief.label,
                      key: const Key('result-label'),
                      style: GameText.title.onPaper,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(debrief.diagnosis, style: GameText.bodyLarge.onPaper),
                    const SizedBox(height: 2),
                    Text(
                      heartsLine(state),
                      key: const Key('hearts-lost'),
                      style: GameText.bodySmall.onPaperSoft,
                    ),
                    if (deciding != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        deciding,
                        key: const Key('deciding-check'),
                        style: GameText.bodySmall.onPaperSoft,
                      ),
                    ],
                    for (final (index, line) in workupLines(
                      debrief,
                      budget: state.caseView?.budget,
                    ).indexed) ...[
                      const SizedBox(height: 2),
                      Text(
                        line,
                        key: Key('workup-line-$index'),
                        style: GameText.bodySmall.onPaperSoft,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Column(
                children: [
                  PixelIcon(transferred ? 'clipboard' : 'star'),
                  Text(
                    '${debrief.score}',
                    key: const Key('score'),
                    style: GameText.numberLarge.onPaper,
                  ),
                  Text('SCORE', style: GameText.label.onPaperSoft),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.s),
        _ShareCard(state: state, debrief: debrief, today: today),
        if (debrief.career case final career?) ...[
          const SizedBox(height: Space.s),
          CareerPanel(
            career: career,
            xpGained: debrief.xpGained,
            rankUp: debrief.rankUp,
          ),
        ],
        if (debrief.locker case final gain? when !gain.isEmpty) ...[
          const SizedBox(height: Space.s),
          _LockerGainCard(gain: gain),
        ],
        const SizedBox(height: Space.s),
        PixelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PixelIcon('idea', scale: 1),
                  const SizedBox(width: Space.s),
                  Text('TEACHING PEARL', style: GameText.label.onPaperSoft),
                ],
              ),
              const SizedBox(height: Space.s),
              Text(debrief.pearl, style: GameText.bodyLarge.onPaper),
              const SizedBox(height: Space.s),
              Text(
                '— ${debrief.author}',
                style: GameText.bodySmall.onPaperSoft,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A new specialty stamp and any achievements this case earned.
class _LockerGainCard extends StatelessWidget {
  const new({required this.gain});

  final LockerGain gain;

  @override
  Widget build(BuildContext context) => PixelPanel(
    key: const Key('locker-gain'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gain.newStamp)
          _GainLine(
            icon: LockerSheet.stampIcons[gain.stamp.id] ?? 'medal',
            label: 'NEW STAMP',
            text: gain.stamp.name,
          ),
        for (final name in gain.unlocked)
          _GainLine(icon: 'medal', label: 'ACHIEVEMENT', text: name),
      ],
    ),
  );
}

class _GainLine extends StatelessWidget {
  const new({required this.icon, required this.label, required this.text});

  final String icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        PixelIcon(icon, scale: 1),
        const SizedBox(width: Space.s),
        Text(label, style: GameText.label.onPaperSoft),
        const SizedBox(width: Space.s),
        Expanded(child: Text(text, style: GameText.body.onPaper)),
      ],
    ),
  );
}

class _ShareCard extends StatelessWidget {
  const new({required this.state, required this.debrief, this.today});

  final CaseState state;
  final Debrief debrief;
  final DateTime? today;

  /// Opens the phone's share sheet, or copies where there is none.
  Future<void> _share(BuildContext context) async {
    final outcome = await NativeShare.share(
      ShareGrid.text(state, debrief, today ?? DateTime.now()),
      withGameLink: true,
    );
    if (!context.mounted) return;
    switch (outcome) {
      case ShareOutcome.copied:
        PixelToast.show(
          context,
          'Copied. Paste it in your group chat.',
          icon: 'check',
        );
      case ShareOutcome.failed:
        PixelToast.show(context, 'Sharing didn’t work. Try again.');
      case ShareOutcome.shared || ShareOutcome.dismissed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    style: PixelBoxStyle.night,
    child: Row(
      children: [
        Expanded(
          child: Text(
            ShareGrid.grid(state, debrief),
            key: const Key('share-grid'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(width: Space.s),
        PixelButton(
          key: const Key('share-button'),
          label: 'Share',
          icon: 'share',
          onPressed: () => unawaited(_share(context)),
        ),
      ],
    ),
  );
}
