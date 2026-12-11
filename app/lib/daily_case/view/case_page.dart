import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/bedside/bedside_game.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/widgets/call_box.dart';
import 'package:app/daily_case/view/widgets/call_feedback.dart';
import 'package:app/daily_case/view/widgets/card_hand.dart';
import 'package:app/daily_case/view/widgets/debrief_panel.dart';
import 'package:app/daily_case/view/widgets/findings_panel.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:flame/game.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The case screen: the Flame bedside on top, Flutter controls below.
/// Expects a [CaseBloc] above it in the tree.
class CasePage extends StatelessWidget {
  const new({this.showScene = true, super.key});

  /// Golden and widget tests turn the Flame scene off; Flame has its own
  /// tests in test/bedside/.
  final bool showScene;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<CaseBloc, CaseState>(
          // Each call the server has judged gets its sound.
          listenWhen: (before, after) =>
              after.calls.length > before.calls.length,
          listener: (context, state) =>
              SoundScope.of(context).play(switch (state.lastCall!.verdict) {
                CallVerdict.correct => Sfx.correct,
                CallVerdict.nearMiss => Sfx.nearMiss,
                CallVerdict.wrong => Sfx.wrong,
              }),
          builder: (context, state) => switch (state.status) {
            CaseStatus.initial || CaseStatus.loading => Center(
              child: PulseLine(
                animate: !MediaQuery.disableAnimationsOf(context),
              ),
            ),
            CaseStatus.failure => Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Couldn't load today's case.",
                      style: GameText.bodyLarge.onNight,
                    ),
                    const SizedBox(height: Space.m),
                    PixelButton(
                      key: const Key('retry-case'),
                      label: 'Try again',
                      onPressed: () =>
                          context.read<CaseBloc>().add(const CaseRequested()),
                    ),
                  ],
                ),
              ),
            ),
            _ => _CaseLayout(state: state, showScene: showScene),
          },
        ),
      ),
    );
  }
}

const double sceneAspectRatio =
    BedsideGame.logicalWidth / BedsideGame.logicalHeight;

class _CaseLayout extends StatelessWidget {
  const new({required this.state, required this.showScene});

  final CaseState state;
  final bool showScene;

  /// Controls never get wider than this; desktops centre them.
  static const double maxControlsWidth = kMaxContentWidth;

  @override
  Widget build(BuildContext context) {
    final scene = AspectRatio(
      aspectRatio: sceneAspectRatio,
      child: showScene
          ? _BedsideScene(caseBloc: context.read<CaseBloc>())
          : const ColoredBox(color: Palette.nightSoft),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Rotated phones and short laptop windows: scene left, controls
        // right, so nothing has to scroll out of the thumb zone.
        if (constraints.maxWidth > constraints.maxHeight * 1.6) {
          return Row(
            children: [
              Expanded(child: Center(child: scene)),
              SizedBox(
                width: math.min(maxControlsWidth, constraints.maxWidth / 2),
                child: _Controls(state: state),
              ),
            ],
          );
        }
        // Portrait: the scene keeps its 4:3 shape but takes at most 36% of
        // the height.
        final sceneHeight = math.min(
          math.min(constraints.maxWidth, maxControlsWidth) / sceneAspectRatio,
          constraints.maxHeight * 0.36,
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxControlsWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: sceneHeight,
                  child: Center(child: scene),
                ),
                Expanded(child: _Controls(state: state)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Complaint, findings or debrief, feedback on the last call, the card
/// hand and the call box.
class _Controls extends StatelessWidget {
  const new({required this.state});

  final CaseState state;

  @override
  Widget build(BuildContext context) {
    final over = state.status == CaseStatus.debrief;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.s, Space.xs, Space.m, 0),
          child: Row(
            children: [
              // Back to the office when the case was opened from it.
              if (ModalRoute.of(context)?.canPop ?? false)
                PixelIconButton(
                  key: const Key('back-to-office'),
                  tooltip: 'Back to the office',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icons.arrow_back,
                )
              else
                const SizedBox(width: Space.xs),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(
                  over
                      ? 'DEBRIEF'
                      : state.caseView?.isZebraFriday ?? false
                      ? 'ZEBRA FRIDAY · SCORE ×1.5'
                      : 'AT THE BEDSIDE',
                  key: const Key('case-heading'),
                  style: GameText.label.onNightSoft,
                ),
              ),
              if (!over) ...[
                if (state.isPick)
                  ClockMeter(
                    key: const Key('clock'),
                    minutes: state.minutesLeft,
                  )
                else
                  TokenMeter(key: const Key('tokens'), tokens: state.tokens),
                const SizedBox(width: Space.m),
              ],
              HeartMeter(
                key: const Key('hearts'),
                hearts: state.hearts,
                max: CaseBloc.startingHearts,
              ),
            ],
          ),
        ),
        Expanded(
          child: over
              ? DebriefPanel(state: state)
              : FindingsPanel(state: state),
        ),
        if (!over) ...[
          CallFeedback(state: state),
          CardHand(state: state),
          CallBox(enabled: state.status == CaseStatus.playing),
        ],
      ],
    );
  }
}

class _BedsideScene extends StatefulWidget {
  const new({required this.caseBloc});

  final CaseBloc caseBloc;

  @override
  State<_BedsideScene> createState() => _BedsideSceneState();
}

class _BedsideSceneState extends State<_BedsideScene> {
  late final BedsideGame _game = BedsideGame(
    caseBloc: widget.caseBloc,
    debug: _debugCubit(),
  );

  DebugCubit? _debugCubit() {
    final cubit = context.read<DebugCubit>();
    return cubit.enabled ? cubit : null;
  }

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
