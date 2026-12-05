import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group(CaseBloc, () {
    late FakeCaseRepository repository;

    setUp(() => repository = FakeCaseRepository());

    CaseState playing() => const CaseState(
      status: CaseStatus.playing,
      caseView: kTestCase,
      tokens: 5,
    );

    blocTest<CaseBloc, CaseState>(
      'loads the case and starts with 5 tokens and 3 hearts',
      build: () => CaseBloc(repository: repository),
      act: (bloc) => bloc.add(const CaseRequested()),
      expect: () => [const CaseState(status: CaseStatus.loading), playing()],
    );

    blocTest<CaseBloc, CaseState>(
      'playing a card spends a token, reveals it and makes the patient talk',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const CardPlayed(CardType.labs)),
      expect: () => [
        playing().copyWith(
          tokens: 4,
          flipped: [CardType.labs],
          mood: PatientMood.talking,
        ),
      ],
    );

    blocTest<CaseBloc, CaseState>(
      'playing a card records it on the server',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const CardPlayed(CardType.labs)),
      verify: (_) => expect(repository.flips, [CardType.labs]),
    );

    blocTest<CaseBloc, CaseState>(
      'a flip the server missed is sent again',
      setUp: () => CaseBloc.flipRetryDelay = Duration.zero,
      tearDown: () =>
          CaseBloc.flipRetryDelay = const Duration(milliseconds: 500),
      build: () => CaseBloc(repository: repository..failFlips = 2),
      seed: playing,
      act: (bloc) async {
        bloc.add(const CardPlayed(CardType.exam));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (_) => expect(repository.flips, [CardType.exam]),
    );

    blocTest<CaseBloc, CaseState>(
      'a reload mid-case keeps flipped cards, lost hearts and near misses',
      build: () => CaseBloc(
        repository: FakeCaseRepository(
          caseView: kTestCase.copyWithProgress(
            const CaseProgress(
              flipped: [CardType.labs, CardType.test],
              wrong: 1,
              nearMisses: 1,
            ),
          ),
        ),
      ),
      act: (bloc) => bloc.add(const CaseRequested()),
      skip: 1,
      verify: (bloc) {
        final state = bloc.state;
        expect(state.status, CaseStatus.playing);
        expect(state.tokens, 3);
        expect(state.flipped, [CardType.labs, CardType.test]);
        expect(state.hearts, 2);
        expect(state.nearMisses, 1);
        expect(state.lastCall, isNull);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'a reload after the case opens on the debrief',
      build: () => CaseBloc(
        repository: FakeCaseRepository(
          caseView: kTestCase.copyWithProgress(
            const CaseProgress(
              flipped: [CardType.history],
              debrief: kTestDebrief,
            ),
          ),
        ),
      ),
      act: (bloc) => bloc.add(const CaseRequested()),
      skip: 1,
      verify: (bloc) {
        expect(bloc.state.status, CaseStatus.debrief);
        expect(bloc.state.debrief, kTestDebrief);
        expect(bloc.state.mood, PatientMood.relieved);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'playing the same card twice costs nothing',
      build: () => CaseBloc(repository: repository),
      seed: () => playing().copyWith(tokens: 4, flipped: [CardType.labs]),
      act: (bloc) => bloc.add(const CardPlayed(CardType.labs)),
      expect: () => <CaseState>[],
    );

    blocTest<CaseBloc, CaseState>(
      'a wrong call costs a heart and keeps playing',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const DiagnosisCalled('pneumonia')),
      expect: () => [
        playing().copyWith(status: CaseStatus.calling),
        playing().copyWith(
          hearts: 2,
          lastVerdict: CallVerdict.wrong,
          calls: [
            const CallAttempt(answer: 'pneumonia', verdict: CallVerdict.wrong),
          ],
          mood: PatientMood.worried,
        ),
      ],
    );

    blocTest<CaseBloc, CaseState>(
      'a near miss keeps every heart and records the call',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const DiagnosisCalled('ACS')),
      expect: () => [
        playing().copyWith(status: CaseStatus.calling),
        playing().copyWith(
          lastVerdict: CallVerdict.nearMiss,
          calls: [
            const CallAttempt(answer: 'ACS', verdict: CallVerdict.nearMiss),
          ],
          mood: PatientMood.worried,
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.heartsLost, 0);
        expect(bloc.state.nearMisses, 1);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'losing the last heart ends the case',
      build: () => CaseBloc(repository: repository),
      seed: () => playing().copyWith(hearts: 1),
      act: (bloc) => bloc.add(const DiagnosisCalled('pneumonia')),
      verify: (bloc) {
        expect(bloc.state.status, CaseStatus.debrief);
        expect(bloc.state.hearts, 0);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'a correct call shows the debrief and relieves the patient',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const DiagnosisCalled('Inferior STEMI')),
      verify: (bloc) {
        expect(bloc.state.status, CaseStatus.debrief);
        expect(bloc.state.debrief, kTestDebrief);
        expect(bloc.state.mood, PatientMood.relieved);
      },
    );
  });
}
