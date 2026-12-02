import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group('CallBox suggestions', () {
    Future<FakeCaseRepository> pumpCase(
      WidgetTester tester, {
      DiagnosisListCubit? diagnoses,
    }) async {
      final repository = FakeCaseRepository();
      final bloc = CaseBloc(repository: repository)..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        const CasePage(showScene: false),
        bloc: bloc,
        diagnoses: diagnoses,
      );
      await tester.pumpAndSettle();
      return repository;
    }

    Finder suggestion(int index) => find.byKey(Key('call-suggestion-$index'));

    testWidgets('typing shows matching diagnoses, with the matched alias', (
      tester,
    ) async {
      await pumpCase(tester);

      await tester.enterText(find.byKey(const Key('call-input')), 'heart');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('call-suggestions')), findsOneWidget);
      expect(
        find.descendant(
          of: suggestion(0),
          matching: find.text('Myocardial infarction'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: suggestion(0), matching: find.text('heart attack')),
        findsOneWidget,
      );
    });

    testWidgets('picking a suggestion fills the field but does not call', (
      tester,
    ) async {
      final repository = await pumpCase(tester);

      await tester.enterText(find.byKey(const Key('call-input')), 'inf');
      await tester.pumpAndSettle();
      await tester.tap(suggestion(0));
      await tester.pumpAndSettle();

      expect(repository.calls, isEmpty);
      expect(find.byKey(const Key('call-suggestions')), findsNothing);
      expect(find.text('Inferior STEMI'), findsOneWidget);

      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();

      expect(repository.calls, ['Inferior STEMI']);
      expect(find.byKey(const Key('debrief')), findsOneWidget);
    });

    testWidgets('Enter calls what was typed, not the top suggestion', (
      tester,
    ) async {
      final repository = await pumpCase(tester);

      await tester.enterText(find.byKey(const Key('call-input')), 'acs');
      await tester.pumpAndSettle();
      expect(suggestion(0), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repository.calls, ['acs']);
    });

    testWidgets('works as plain text when the list fails to load', (
      tester,
    ) async {
      final diagnoses = DiagnosisListCubit(
        repository: FakeDiagnosisRepository(fails: true),
      );
      addTearDown(diagnoses.close);
      await diagnoses.load();
      final repository = await pumpCase(tester, diagnoses: diagnoses);

      await tester.enterText(
        find.byKey(const Key('call-input')),
        'inferior STEMI',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('call-suggestions')), findsNothing);
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();

      expect(repository.calls, ['inferior STEMI']);
    });
  });
}
