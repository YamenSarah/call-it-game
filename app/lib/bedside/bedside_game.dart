import 'package:app/bedside/components/mood_bubble.dart';
import 'package:app/bedside/components/patient.dart';
import 'package:app/bedside/components/patient_look.dart';
import 'package:app/bedside/components/symptom_bubbles.dart';
import 'package:app/bedside/components/ward_room.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The bedside scene: the top half of the case screen, seen from the foot of
/// the bed.
///
/// The game never owns game rules. It receives the same [CaseBloc] the
/// Flutter widgets use and only draws what the state says.
class BedsideGame extends FlameGame {
  new({required this.caseBloc, this.debug})
    : super(
        camera: CameraComponent.withFixedResolution(
          width: logicalWidth,
          height: logicalHeight,
        ),
      );

  /// The bedside canvas in art pixels (GDD: 192 by 144, shown at 2x or more).
  static const double logicalWidth = 192;
  static const double logicalHeight = 144;

  /// The bubble icons the scene can show (symptoms, cards and moods).
  static const List<String> iconNames = [
    ...['speech', 'stethoscope', 'test_tube', 'xray', 'ecg'],
    ...['question', 'lightning', 'sparkle'],
  ];

  static String iconPath(String name) => 'icons/$name.png';

  final CaseBloc caseBloc;

  /// Staging's debug tools, if on: they can swap the patient in the bed.
  final DebugCubit? debug;

  @override
  Color backgroundColor() => const Color(0xFF1A2630);

  @override
  Future<void> onLoad() async {
    await images.loadAll([
      WardRoom.assetPath,
      for (final look in PatientLook.values) look.assetPath,
      for (final name in iconNames) iconPath(name),
      for (final symptom in SymptomIcon.values) iconPath(symptom.name),
    ]);
    camera.viewfinder.anchor = Anchor.topLeft;
    await world.add(
      FlameBlocProvider<CaseBloc, CaseState>.value(
        value: caseBloc,
        children: [
          WardRoom(),
          Patient(debug: debug),
          // Above the patient's head, clear of the monitor and IV stand.
          SymptomBubbles(position: Vector2(97, 30)),
          // Beside the head, as if the patient were speaking.
          MoodBubble(position: Vector2(124, 52)),
        ],
      ),
    );
  }
}
