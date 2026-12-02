import 'package:app/bedside/components/patient.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The bedside scene: the top half of the case screen.
///
/// The game never owns game rules. It receives the same [CaseBloc] the
/// Flutter widgets use and only draws what the state says.
class BedsideGame extends FlameGame {
  new({required this.caseBloc})
    : super(
        camera: CameraComponent.withFixedResolution(
          width: logicalWidth,
          height: logicalHeight,
        ),
      );

  /// The bedside canvas in art pixels (GDD: 192 by 144, shown at 2x or more).
  static const double logicalWidth = 192;
  static const double logicalHeight = 144;

  final CaseBloc caseBloc;

  @override
  Color backgroundColor() => const Color(0xFF1A2630);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    await world.add(
      FlameBlocProvider<CaseBloc, CaseState>.value(
        value: caseBloc,
        children: [
          Patient(position: Vector2(logicalWidth / 2, logicalHeight * 0.6)),
        ],
      ),
    );
  }
}
