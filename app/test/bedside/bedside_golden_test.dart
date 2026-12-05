@Tags(['golden'])
library;

import 'package:app/bedside/bedside_game.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _MockCaseBloc extends MockBloc<CaseEvent, CaseState> implements CaseBloc;

/// The bedside scene at 2x with each patient look, so art changes show up
/// in review. Update with: flutter test --tags golden --update-goldens
void main() {
  const looks = [
    'older_woman',
    'man_dark_hair',
    'young_woman',
    'older_man',
    'woman_bob',
    'man_beard',
    'man_glasses',
    'older_man_bald',
    'older_woman_glasses',
    'woman_curly',
    'woman_hijab',
    'woman_ponytail',
    'young_man_curly',
  ];

  for (final look in looks) {
    final bloc = _MockCaseBloc();
    whenListen(
      bloc,
      const Stream<CaseState>.empty(),
      initialState: CaseState(
        status: CaseStatus.playing,
        caseView: CaseView(
          id: kTestCase.id,
          playId: kTestCase.playId,
          chiefComplaint: kTestCase.chiefComplaint,
          vitals: kTestCase.vitals,
          cards: kTestCase.cards,
          patient: look,
          symptoms: const [
            SymptomIcon.heart,
            SymptomIcon.lungs,
            SymptomIcon.fever,
          ],
        ),
        mood: PatientMood.talking,
        flipped: const [CardType.labs],
      ),
    );

    testGolden(
      'bedside with $look',
      (game, tester) async {
        // The images load for real, so wait for onLoad, not just a frame.
        await game.loaded;
        await game.ready();
        game.update(1);
      },
      game: BedsideGame(caseBloc: bloc),
      size: Vector2(
        BedsideGame.logicalWidth * 2,
        BedsideGame.logicalHeight * 2,
      ),
      goldenFile: 'goldens/bedside_$look.png',
    );
  }
}
