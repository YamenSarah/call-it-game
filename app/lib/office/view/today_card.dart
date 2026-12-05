import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/office/view/next_case_countdown.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_chip.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The "Today" card in the thumb zone: today's chief complaint and the
/// button into the case. This is how the player starts the day's case.
/// Once it is done, it counts down to the next one.
class TodayCard extends StatelessWidget {
  const new({required this.onOpen, this.now, super.key});

  final VoidCallback onOpen;

  /// The clock for the next-case countdown; tests pin it.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) => BlocBuilder<CaseBloc, CaseState>(
    builder: (context, state) {
      final (chip, chipStyle, action) = switch (state.status) {
        CaseStatus.initial || CaseStatus.loading => (null, null, null),
        CaseStatus.failure => (null, null, null),
        CaseStatus.debrief => ('Done', PixelBoxStyle.sage, 'See debrief'),
        CaseStatus.playing || CaseStatus.calling =>
          state.flipped.isEmpty &&
                  state.heartsLost == 0 &&
                  state.nearMisses == 0
              ? ('New', PixelBoxStyle.warning, 'See patient')
              : ('In progress', PixelBoxStyle.warning, 'Back to patient'),
      };
      return PixelPanel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const PixelIcon('chart', scale: 1),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text(
                    state.caseView?.isZebraFriday ?? false
                        ? 'ZEBRA FRIDAY · RARE CASE'
                        : 'TODAY’S CASE',
                    key: const Key('today-label'),
                    style: GameText.label.onPaperSoft,
                  ),
                ),
                if (chip != null) PixelChip(label: chip, style: chipStyle!),
              ],
            ),
            const SizedBox(height: Space.s),
            switch (state.status) {
              CaseStatus.initial || CaseStatus.loading => Row(
                key: const Key('today-loading'),
                children: [
                  PulseLine(
                    width: 64,
                    color: Palette.amberDeep,
                    animate: !MediaQuery.disableAnimationsOf(context),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Text(
                      'Pulling the chart...',
                      key: const Key('today-complaint'),
                      style: GameText.body.onPaperSoft,
                    ),
                  ),
                ],
              ),
              CaseStatus.failure => Text(
                'Couldn’t load today’s case.',
                key: const Key('today-complaint'),
                style: GameText.bodyLarge.onPaper,
              ),
              _ => Text(
                state.caseView!.chiefComplaint,
                key: const Key('today-complaint'),
                style: GameText.bodyLarge.onPaper,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            },
            if (state.status == CaseStatus.debrief) ...[
              const SizedBox(height: Space.s),
              NextCaseCountdown(now: now),
            ],
            const SizedBox(height: Space.m),
            if (state.status == CaseStatus.failure)
              PixelButton(
                key: const Key('retry-case'),
                label: 'Try again',
                kind: PixelButtonKind.secondary,
                expand: true,
                onPressed: () =>
                    context.read<CaseBloc>().add(const CaseRequested()),
              )
            else
              PixelButton(
                key: const Key('open-case'),
                label: action ?? 'See patient',
                expand: true,
                onPressed: action == null ? null : onOpen,
              ),
          ],
        ),
      );
    },
  );
}
