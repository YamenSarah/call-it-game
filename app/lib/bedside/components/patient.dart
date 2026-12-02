import 'dart:ui';

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

/// Stand-in patient: a block whose colour shows the mood until the PixelLab
/// sprites land. Swap the render for a sprite group keyed by [mood]; keep the
/// bloc wiring as it is.
class Patient extends PositionComponent
    with FlameBlocListenable<CaseBloc, CaseState> {
  new({super.position}) : super(size: Vector2(48, 56), anchor: Anchor.center);

  PatientMood mood = PatientMood.calm;

  // Reused every frame; never allocate in render or update.
  final Paint _paint = Paint()..color = _moodColors[PatientMood.calm]!;

  static const Map<PatientMood, Color> _moodColors = {
    PatientMood.calm: Color(0xFF8FB6D9),
    PatientMood.talking: Color(0xFFD6DDE2),
    PatientMood.worried: Color(0xFFF0B44C),
    PatientMood.pain: Color(0xFFFF6B5E),
    PatientMood.relieved: Color(0xFF5BE37D),
  };

  @override
  bool listenWhen(CaseState previousState, CaseState newState) =>
      previousState.mood != newState.mood;

  @override
  void onNewState(CaseState state) {
    mood = state.mood;
    _paint.color = _moodColors[mood]!;
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRect(size.toRect(), _paint);
  }
}
