import 'package:app/bedside/bedside_game.dart';
import 'package:app/bedside/components/patient.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockCaseBloc extends MockBloc<CaseEvent, CaseState> implements CaseBloc;

void main() {
  group(Patient, () {
    late _MockCaseBloc bloc;

    setUp(() {
      bloc = _MockCaseBloc();
      whenListen(
        bloc,
        Stream.fromIterable(const [
          CaseState(mood: PatientMood.talking),
          CaseState(mood: PatientMood.relieved),
        ]),
        initialState: const CaseState(),
      );
    });

    testWithGame<BedsideGame>(
      'follows the mood in the case bloc',
      () => BedsideGame(caseBloc: bloc),
      (game) async {
        await game.ready();
        final patient = game.world.descendants().whereType<Patient>().single;

        // Let the mocked state stream deliver both states.
        await Future<void>.delayed(Duration.zero);
        game.update(0);

        expect(patient.mood, PatientMood.relieved);
      },
    );
  });
}
