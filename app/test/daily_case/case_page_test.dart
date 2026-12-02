import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group(CasePage, () {
    // Create blocs inside the test body, not in setUp: testWidgets runs in a
    // fake-async zone, and a bloc made outside it processes events where
    // pump() can't flush them.
    Future<CaseBloc> pumpCase(WidgetTester tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(const CasePage(showScene: false), bloc: bloc);
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets('tapping a card shows its finding and spends a token', (
      tester,
    ) async {
      await pumpCase(tester);

      expect(find.text('Tokens 5 · Hearts 3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('card-labs')));
      await tester.pumpAndSettle();

      expect(find.text('Troponin 1,240 ng/L.'), findsOneWidget);
      expect(find.text('Tokens 4 · Hearts 3'), findsOneWidget);
    });

    testWidgets('a correct call shows the debrief', (tester) async {
      await pumpCase(tester);

      await tester.enterText(
        find.byKey(const Key('call-input')),
        'inferior STEMI',
      );
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('debrief')), findsOneWidget);
      expect(find.text('Score 85'), findsOneWidget);
    });
  });
}
