import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(OfficeCubit, () {
    blocTest<OfficeCubit, OfficeState>(
      'reduced motion never plays a scene, even when asked for the next',
      build: OfficeCubit.new,
      act: (cubit) => cubit
        ..entered(reducedMotion: true)
        ..playNextScene(),
      expect: () => const [
        OfficeState(
          scenario: IntroScenario.pager,
          phase: OfficePhase.idle,
          run: 1,
          reducedMotion: true,
        ),
      ],
    );

    blocTest<OfficeCubit, OfficeState>(
      'the first visit plays the opening scene; later visits do not',
      build: () => OfficeCubit(scenario: IntroScenario.firstWeek),
      act: (cubit) => cubit
        ..entered(reducedMotion: false)
        ..introFinished()
        ..entered(reducedMotion: false),
      expect: () => const [
        OfficeState(
          scenario: IntroScenario.firstWeek,
          phase: OfficePhase.intro,
          run: 1,
        ),
        OfficeState(
          scenario: IntroScenario.firstWeek,
          phase: OfficePhase.idle,
          run: 1,
        ),
      ],
    );

    blocTest<OfficeCubit, OfficeState>(
      'reduced motion goes straight to idle',
      build: OfficeCubit.new,
      act: (cubit) => cubit.entered(reducedMotion: true),
      expect: () => const [
        OfficeState(
          scenario: IntroScenario.pager,
          phase: OfficePhase.idle,
          run: 1,
          reducedMotion: true,
        ),
      ],
    );

    blocTest<OfficeCubit, OfficeState>(
      'playing the next scene cycles through all of them',
      build: OfficeCubit.new,
      act: (cubit) {
        cubit.entered(reducedMotion: false);
        for (var i = 0; i < IntroScenario.values.length; i++) {
          cubit.playNextScene();
        }
      },
      verify: (cubit) {
        expect(cubit.state.scenario, IntroScenario.pager);
        expect(cubit.state.phase, OfficePhase.intro);
        expect(cubit.state.run, 1 + IntroScenario.values.length);
      },
    );

    blocTest<OfficeCubit, OfficeState>(
      'turning reduced motion on ends a running scene',
      build: OfficeCubit.new,
      act: (cubit) => cubit
        ..entered(reducedMotion: false)
        ..setReducedMotion(reducedMotion: true),
      verify: (cubit) {
        expect(cubit.state.phase, OfficePhase.idle);
        expect(cubit.state.reducedMotion, isTrue);
      },
    );
  });

  group(IntroScenario, () {
    test('each day has a scene and consecutive days differ', () {
      final monday = IntroScenario.forDay(DateTime(2026, 12, 7));
      final tuesday = IntroScenario.forDay(DateTime(2026, 12, 8));
      expect(tuesday, monday.next);
      // The time of day does not matter.
      expect(IntroScenario.forDay(DateTime(2026, 12, 7, 23, 59)), monday);
    });
  });
}
