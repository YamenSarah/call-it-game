import 'dart:ui';

import 'package:app/bedside/bedside_game.dart';
import 'package:app/bedside/components/patient_look.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

/// The patient in the bed. Always calm and upright (art/STYLE.md): the
/// sprite never changes with the mood; `MoodBubble` and `SymptomBubbles`
/// show it instead. The sprite stays still because its transparent pixels
/// rely on the ward room underneath lining up exactly.
class Patient extends PositionComponent
    with
        HasGameReference<BedsideGame>,
        FlameBlocListenable<CaseBloc, CaseState> {
  new({this.debug})
    : super(
        position: Vector2(PatientLook.offsetX, PatientLook.offsetY),
        size: Vector2(PatientLook.width, PatientLook.height),
      );

  /// Staging's debug tools, which can swap in another patient.
  final DebugCubit? debug;

  PatientMood mood = PatientMood.calm;

  /// The case's own patient. Null until a case has loaded; the bed stays
  /// empty until then.
  PatientLook? caseLook;

  /// The patient the debug tools picked instead, if any.
  PatientLook? debugLook;

  /// The patient drawn: the debug pick over the case's own, once a case
  /// has loaded.
  PatientLook? get look => caseLook == null ? null : debugLook ?? caseLook;

  final Map<PatientLook, Sprite> _sprites = {};
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  @override
  Future<void> onLoad() async {
    for (final look in PatientLook.values) {
      _sprites[look] = Sprite(game.images.fromCache(look.assetPath));
    }
    if (debug case final debug?) {
      debugLook = debug.state.patient;
      await add(
        FlameBlocListener<DebugCubit, DebugState>(
          bloc: debug,
          onNewState: (state) => debugLook = state.patient,
        ),
      );
    }
  }

  @override
  bool listenWhen(CaseState previousState, CaseState newState) =>
      previousState.mood != newState.mood ||
      previousState.caseView != newState.caseView;

  @override
  void onInitialState(CaseState state) => onNewState(state);

  @override
  void onNewState(CaseState state) {
    mood = state.mood;
    final caseView = state.caseView;
    caseLook = caseView == null
        ? null
        : PatientLook.resolve(
            caseId: caseView.id,
            name: caseView.patient,
            chiefComplaint: caseView.chiefComplaint,
          );
  }

  @override
  void render(Canvas canvas) {
    final sprite = _sprites[look];
    if (sprite == null) return;
    sprite.render(canvas, overridePaint: _paint);
  }
}
