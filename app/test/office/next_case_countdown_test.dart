import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/office/view/next_case_countdown.dart';
import 'package:app/office/view/today_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  test('says hours and minutes, rounding up', () {
    expect(
      NextCaseCountdown.remaining(
        const Duration(hours: 7, minutes: 11, seconds: 5),
      ),
      '7h 12m',
    );
    expect(NextCaseCountdown.remaining(const Duration(seconds: 30)), '1m');
    expect(NextCaseCountdown.remaining(const Duration(minutes: 59)), '59m');
    expect(NextCaseCountdown.remaining(Duration.zero), isNull);
  });

  testWidgets('a finished case counts down and rolls over at midnight', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 5, 23, 58, 30);
    final repository = FakeCaseRepository(
      caseView: kTestCase.copyWithProgress(
        const CaseProgress(flipped: [CardType.labs], debrief: kTestDebrief),
      ),
    );
    final bloc = CaseBloc(repository: repository)..add(const CaseRequested());
    addTearDown(bloc.close);
    await tester.pumpWithBloc(
      Scaffold(
        body: TodayCard(onOpen: () {}, now: () => now),
      ),
      bloc: bloc,
    );
    await tester.pump();

    expect(find.bySemanticsLabel('Next patient in 2m'), findsOneWidget);
    expect(repository.fetches, 1);

    now = DateTime(2026, 12, 5, 23, 59, 59, 500);
    await tester.pump(const Duration(seconds: 20));
    await tester.pump(const Duration(seconds: 2));
    expect(repository.fetches, 2);
  });

  testWidgets('a Zebra Friday says so on the Today card', (tester) async {
    final bloc = CaseBloc(
      repository: FakeCaseRepository(
        caseView: kTestCase.copyWithProgress(
          const CaseProgress(),
          variant: CaseVariant.zebraFriday,
        ),
      ),
    )..add(const CaseRequested());
    addTearDown(bloc.close);
    await tester.pumpWithBloc(
      Scaffold(body: TodayCard(onOpen: () {})),
      bloc: bloc,
    );
    await tester.pump();
    expect(find.text('ZEBRA FRIDAY · RARE CASE'), findsOneWidget);
  });
}
