import 'dart:math' as math;

import 'package:app/bedside/bedside_game.dart';
import 'package:app/bedside/components/icon_bubble.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

/// Up to [maxBubbles] symptom bubbles in a row above the patient, from
/// `CaseView.symptoms`. Symptoms live here and on the cards, never on the
/// patient's body or face (art/STYLE.md).
class SymptomBubbles extends PositionComponent
    with
        HasGameReference<BedsideGame>,
        FlameBlocListenable<CaseBloc, CaseState> {
  /// [position] is the bottom centre of the row (the bubbles' tail tips).
  new({super.position}) : super(anchor: Anchor.bottomCenter);

  static const int maxBubbles = 3;
  static const double gap = 2;

  List<SymptomIcon> symptoms = const [];
  final List<IconBubble> _bubbles = [];

  @override
  Future<void> onLoad() async {
    for (var i = 0; i < maxBubbles; i++) {
      _bubbles.add(IconBubble());
    }
    await addAll(_bubbles);
  }

  @override
  bool listenWhen(CaseState previousState, CaseState newState) =>
      previousState.caseView?.symptoms != newState.caseView?.symptoms;

  @override
  void onInitialState(CaseState state) => onNewState(state);

  @override
  void onNewState(CaseState state) {
    symptoms = (state.caseView?.symptoms ?? const []).take(maxBubbles).toList();
    final count = symptoms.length;
    const step = IconBubble.bubbleSize + gap;
    size.setValues(
      math.max(0, count * step - gap),
      IconBubble.bubbleSize + IconBubble.tailSize,
    );
    for (var i = 0; i < maxBubbles; i++) {
      final bubble = _bubbles[i];
      if (i < count) {
        bubble
          ..position.setValues(i * step + IconBubble.bubbleSize / 2, size.y)
          ..icon = Sprite(
            game.images.fromCache(BedsideGame.iconPath(symptoms[i].name)),
          );
      } else {
        bubble.icon = null;
      }
    }
  }
}
