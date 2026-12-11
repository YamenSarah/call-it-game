import 'package:app/bedside/bedside_game.dart';
import 'package:app/bedside/components/icon_bubble.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

/// The bubble beside the patient's head: what the last workup card was while
/// they talk, a question mark when the call missed, a sparkle when it was
/// right. This is how the patient "reacts"; their face never changes.
class MoodBubble extends IconBubble
    with
        HasGameReference<BedsideGame>,
        FlameBlocListenable<CaseBloc, CaseState> {
  new({super.position});

  /// The icon file shown for [state], or null for no bubble.
  static String? iconFor(CaseState state) => switch (state.mood) {
    PatientMood.calm => null,
    PatientMood.talking when state.flipped.isNotEmpty =>
      // Pick mode: the card of the newest order, not of the newest card.
      switch (state.orders.lastOrNull?.card ?? state.flipped.last) {
        CardType.history => 'speech',
        CardType.exam => 'stethoscope',
        CardType.labs => 'test_tube',
        CardType.imaging => 'xray',
        CardType.test => 'ecg',
      },
    PatientMood.talking => 'speech',
    PatientMood.worried => 'question',
    PatientMood.pain => 'lightning',
    PatientMood.relieved => 'sparkle',
  };

  String? iconName;

  @override
  bool listenWhen(CaseState previousState, CaseState newState) =>
      previousState.mood != newState.mood ||
      previousState.flipped != newState.flipped ||
      previousState.orders != newState.orders;

  @override
  void onInitialState(CaseState state) => onNewState(state);

  @override
  void onNewState(CaseState state) {
    iconName = iconFor(state);
    final name = iconName;
    icon = name == null
        ? null
        : Sprite(game.images.fromCache(BedsideGame.iconPath(name)));
  }
}
