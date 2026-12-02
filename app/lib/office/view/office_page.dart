import 'dart:math' as math;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:app/office/office_game.dart';
import 'package:app/office/view/today_card.dart';
import 'package:flame/game.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Home screen: the Intern office on top, the Today card in the thumb zone.
/// Tapping the case file or the card opens today's case. Expects a
/// [CaseBloc] above it in the tree.
class OfficePage extends StatelessWidget {
  const new({this.showScene = true, super.key});

  /// Golden and widget tests turn the Flame scene off; Flame has its own
  /// tests in test/office/.
  final bool showScene;

  /// Controls never get wider than this; desktops centre them.
  static const double maxControlsWidth = 480;

  void openCase(BuildContext context) {
    // The case lives in the app-wide CaseBloc, so the route needs nothing.
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CasePage(showScene: showScene)),
    );
  }

  /// What a tapped prop does: the case file opens today's case, the other
  /// props belong to features that are not built yet.
  void openProp(BuildContext context, OfficeProp prop) {
    if (prop == OfficeProp.caseFile) {
      if (context.read<CaseBloc>().state.caseView != null) openCase(context);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${prop.label}: coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    final scene = AspectRatio(
      aspectRatio: OfficeGame.logicalWidth / OfficeGame.logicalHeight,
      child: showScene
          ? _OfficeScene(onPropOpened: (prop) => openProp(context, prop))
          : const ColoredBox(color: Color(0xFF1A2630)),
    );
    final card = TodayCard(onOpen: () => openCase(context));
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Rotated phones and laptops: office left, card right.
            if (constraints.maxWidth > constraints.maxHeight * 1.2) {
              return Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(child: scene),
                    ),
                  ),
                  SizedBox(
                    width: math.min(maxControlsWidth, constraints.maxWidth / 2),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(child: card),
                    ),
                  ),
                ],
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxControlsWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: Center(child: scene)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: card,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OfficeScene extends StatefulWidget {
  const new({required this.onPropOpened});

  final ValueChanged<OfficeProp> onPropOpened;

  @override
  State<_OfficeScene> createState() => _OfficeSceneState();
}

class _OfficeSceneState extends State<_OfficeScene> {
  // The game outlives rebuilds; it always calls the latest callback.
  late final OfficeGame _game = OfficeGame(
    onPropOpened: (prop) => widget.onPropOpened(prop),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your office. Tap the case file to see today’s patient.',
    child: GameWidget(game: _game),
  );
}
