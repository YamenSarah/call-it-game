import 'package:app/office/models/intro_scenario.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

part 'office_state.dart';

/// What the office scene is doing: playing its opening scene or idling.
/// The Flutter page shows the banner and the skip button from this, and
/// the Flame scene plays what it says. Lives above the navigator so the
/// office is the same when the player comes back from a case.
class OfficeCubit extends Cubit<OfficeState> {
  new({IntroScenario scenario = IntroScenario.pager})
    : super(OfficeState(scenario: scenario));

  /// The player walked into the office. The first time in a session this
  /// starts the opening scene, unless [reducedMotion] is on.
  void entered({required bool reducedMotion}) {
    if (state.phase != OfficePhase.closed) {
      if (reducedMotion != state.reducedMotion) {
        setReducedMotion(reducedMotion: reducedMotion);
      }
      return;
    }
    emit(
      state.copyWith(
        phase: reducedMotion ? OfficePhase.idle : OfficePhase.intro,
        reducedMotion: reducedMotion,
        run: state.run + 1,
      ),
    );
  }

  /// The player skipped the scene, or it played to its end.
  void introFinished() {
    if (state.phase == OfficePhase.intro) {
      emit(state.copyWith(phase: OfficePhase.idle));
    }
  }

  /// Plays the next opening scene (Settings, "Play the next scene").
  /// Does nothing under reduced motion: there is no scene to watch.
  void playNextScene() {
    if (state.reducedMotion) return;
    emit(
      state.copyWith(
        phase: OfficePhase.intro,
        scenario: state.phase == OfficePhase.closed
            ? state.scenario
            : state.scenario.next,
        run: state.run + 1,
      ),
    );
  }

  void setReducedMotion({required bool reducedMotion}) {
    emit(
      state.copyWith(
        reducedMotion: reducedMotion,
        // Reduced motion ends a running scene on its last frame.
        phase: reducedMotion && state.phase == OfficePhase.intro
            ? OfficePhase.idle
            : state.phase,
      ),
    );
  }
}
