import 'dart:math' as math;

import 'package:app/bedside/bedside_game.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/widgets/call_box.dart';
import 'package:app/daily_case/view/widgets/call_feedback.dart';
import 'package:app/daily_case/view/widgets/card_hand.dart';
import 'package:app/daily_case/view/widgets/debrief_panel.dart';
import 'package:app/daily_case/view/widgets/findings_panel.dart';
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
        child: BlocBuilder<CaseBloc, CaseState>(
          builder: (context, state) => switch (state.status) {
            CaseStatus.initial || CaseStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            CaseStatus.failure => const Center(
              child: Text("Couldn't load today's case."),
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
  static const double maxControlsWidth = 480;

  @override
  Widget build(BuildContext context) {
    final scene = AspectRatio(
      aspectRatio: sceneAspectRatio,
      child: showScene
          ? _BedsideScene(caseBloc: context.read<CaseBloc>())
          : const ColoredBox(color: Color(0xFF1A2630)),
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
        // Portrait: the scene keeps its 4:3 shape but takes at most 40% of
        // the height.
        final sceneHeight = math.min(
          math.min(constraints.maxWidth, maxControlsWidth) / sceneAspectRatio,
          constraints.maxHeight * 0.4,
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              // Back to the office when the case was opened from it.
              if (ModalRoute.of(context)?.canPop ?? false)
                IconButton(
                  key: const Key('back-to-office'),
                  tooltip: 'Back to the office',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back),
                ),
              Expanded(
                child: Text(
                  state.caseView!.chiefComplaint,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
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
  late final BedsideGame _game = BedsideGame(caseBloc: widget.caseBloc);

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
