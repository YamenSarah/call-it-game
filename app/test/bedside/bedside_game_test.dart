import 'package:app/bedside/bedside_game.dart';
import 'package:app/bedside/components/icon_bubble.dart';
import 'package:app/bedside/components/mood_bubble.dart';
import 'package:app/bedside/components/patient.dart';
import 'package:app/bedside/components/patient_look.dart';
import 'package:app/bedside/components/symptom_bubbles.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _MockCaseBloc extends MockBloc<CaseEvent, CaseState> implements CaseBloc;

const _caseWithPatient = CaseView(
  id: 'chest-pain',
  playId: 'play',
  chiefComplaint: 'Chest pain',
  vitals: {},
  cards: [],
  patient: 'older_man',
  symptoms: [SymptomIcon.heart, SymptomIcon.lungs],
);

/// Loads the scene, lets the mocked state stream deliver its states, then
/// lets effects run.
Future<void> _runScene(BedsideGame game) async {
  await game.ready();
  await Future<void>.delayed(Duration.zero);
  game.update(1);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockCaseBloc bloc;

  setUp(() => bloc = _MockCaseBloc());

  group(Patient, () {
    late DebugCubit debug;

    testWithGame<BedsideGame>(
      "staging's debug tools swap in another patient, and back",
      () {
        whenListen(
          bloc,
          const Stream<CaseState>.empty(),
          initialState: const CaseState(caseView: _caseWithPatient),
        );
        debug = DebugCubit(enabled: true);
        return BedsideGame(caseBloc: bloc, debug: debug);
      },
      (game) async {
        await _runScene(game);
        final patient = game.world.descendants().whereType<Patient>().single;
        expect(patient.look, PatientLook.olderMan);

        debug.nextPatient();
        await Future<void>.delayed(Duration.zero);
        expect(patient.look, PatientLook.newSet.first);

        debug.resetPatient();
        await Future<void>.delayed(Duration.zero);
        expect(patient.look, PatientLook.olderMan);
        await debug.close();
      },
    );

    testWithGame<BedsideGame>(
      'shows the look the case names and follows the mood',
      () {
        whenListen(
          bloc,
          Stream.fromIterable(const [
            CaseState(caseView: _caseWithPatient, mood: PatientMood.talking),
            CaseState(caseView: _caseWithPatient, mood: PatientMood.relieved),
          ]),
          initialState: const CaseState(),
        );
        return BedsideGame(caseBloc: bloc);
      },
      (game) async {
        await _runScene(game);
        final patient = game.world.descendants().whereType<Patient>().single;

        expect(patient.mood, PatientMood.relieved);
        expect(patient.look, PatientLook.olderMan);
      },
    );

    testWithGame<BedsideGame>(
      'leaves the bed empty until a case loads',
      () {
        whenListen(
          bloc,
          const Stream<CaseState>.empty(),
          initialState: const CaseState(),
        );
        return BedsideGame(caseBloc: bloc);
      },
      (game) async {
        await _runScene(game);
        final patient = game.world.descendants().whereType<Patient>().single;

        expect(patient.look, isNull);
      },
    );

    testWithGame<BedsideGame>(
      'is already drawn when the scene opens mid-case',
      () {
        whenListen(
          bloc,
          const Stream<CaseState>.empty(),
          initialState: const CaseState(
            status: CaseStatus.playing,
            caseView: kTestCase,
          ),
        );
        return BedsideGame(caseBloc: bloc);
      },
      (game) async {
        await _runScene(game);
        final patient = game.world.descendants().whereType<Patient>().single;

        // kTestCase is a "62-year-old man with crushing chest pain".
        expect(
          patient.look,
          PatientLook.resolve(
            caseId: kTestCase.id,
            chiefComplaint: kTestCase.chiefComplaint,
          ),
        );
        expect(
          patient.look,
          isIn([PatientLook.olderMan, PatientLook.olderManBald]),
        );
      },
    );
  });

  group(SymptomBubbles, () {
    testWithGame<BedsideGame>(
      'shows one bubble per symptom in the case',
      () {
        whenListen(
          bloc,
          const Stream<CaseState>.empty(),
          initialState: const CaseState(caseView: _caseWithPatient),
        );
        return BedsideGame(caseBloc: bloc);
      },
      (game) async {
        await _runScene(game);
        final bubbles = game.world
            .descendants()
            .whereType<SymptomBubbles>()
            .single;

        expect(bubbles.symptoms, [SymptomIcon.heart, SymptomIcon.lungs]);
        expect(
          bubbles.children.whereType<IconBubble>().where((b) => b.icon != null),
          hasLength(2),
        );
      },
    );
  });

  group(MoodBubble, () {
    test('maps moods and the last card to icons', () {
      expect(MoodBubble.iconFor(const CaseState()), isNull);
      expect(
        MoodBubble.iconFor(
          const CaseState(
            mood: PatientMood.talking,
            flipped: [CardType.history, CardType.test],
          ),
        ),
        'ecg',
      );
      expect(
        MoodBubble.iconFor(const CaseState(mood: PatientMood.worried)),
        'question',
      );
      expect(
        MoodBubble.iconFor(const CaseState(mood: PatientMood.relieved)),
        'sparkle',
      );
    });

    testWithGame<BedsideGame>(
      'pops up when a card is played',
      () {
        whenListen(
          bloc,
          Stream.fromIterable(const [
            CaseState(
              caseView: kTestCase,
              mood: PatientMood.talking,
              flipped: [CardType.labs],
            ),
          ]),
          initialState: const CaseState(caseView: kTestCase),
        );
        return BedsideGame(caseBloc: bloc);
      },
      (game) async {
        await _runScene(game);
        final bubble = game.world.descendants().whereType<MoodBubble>().single;

        expect(bubble.iconName, 'test_tube');
        expect(bubble.icon, isNotNull);
      },
    );
  });

  group(PatientLook, () {
    test('fits the age and sex in the complaint when no look is named', () {
      PatientLook from(String complaint) =>
          PatientLook.resolve(caseId: 'c', chiefComplaint: complaint);

      expect(
        from('70-year-old woman with dyspnea'),
        isIn([PatientLook.olderWoman, PatientLook.olderWomanGlasses]),
      );
      expect(
        from('34-year-old man with a cough'),
        isIn([
          PatientLook.manDarkHair,
          PatientLook.youngManCurly,
          PatientLook.manGlasses,
          PatientLook.manBeard,
        ]),
      );
      expect(
        from('A 58-year-old male smoker'),
        isIn([PatientLook.olderMan, PatientLook.olderManBald]),
      );
      expect(
        from('25-year-old woman with headache'),
        isIn([
          PatientLook.youngWoman,
          PatientLook.womanBob,
          PatientLook.womanCurly,
          PatientLook.womanHijab,
          PatientLook.womanPonytail,
        ]),
      );
    });

    test('uses the named look, else a stable pick from the case id', () {
      expect(
        PatientLook.resolve(caseId: 'x', name: 'young_woman'),
        PatientLook.youngWoman,
      );
      expect(
        PatientLook.resolve(caseId: 'x', name: 'woman_hijab'),
        PatientLook.womanHijab,
      );
      expect(
        PatientLook.resolve(caseId: 'abc', name: 'unknown'),
        PatientLook.resolve(caseId: 'abc'),
      );
    });
  });
}
