import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:app/office/view/office_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group(OfficePage, () {
    testWidgets('shows the chief complaint and opens the case', (tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);

      await tester.pumpWithBloc(const OfficePage(showScene: false), bloc: bloc);
      await tester.pumpAndSettle();
      expect(find.text(kTestCase.chiefComplaint), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-case')));
      await tester.pumpAndSettle();
      expect(find.byType(CasePage), findsOneWidget);

      // The case screen was pushed from the office, so it can go back.
      await tester.tap(find.byKey(const Key('back-to-office')));
      await tester.pumpAndSettle();
      expect(find.byType(CasePage), findsNothing);
      expect(find.byType(OfficePage), findsOneWidget);
    });

    testWidgets('keeps the button off until the case loads', (tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);

      await tester.pumpWithBloc(const OfficePage(showScene: false), bloc: bloc);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('open-case')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('the case file opens the case; other props are coming soon', (
      tester,
    ) async {
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(const OfficePage(showScene: false), bloc: bloc);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      OfficePage page() => tester.widget<OfficePage>(find.byType(OfficePage));

      page().openProp(context, OfficeProp.door);
      await tester.pump();
      expect(find.text('Door: coming soon'), findsOneWidget);

      page().openProp(context, OfficeProp.caseFile);
      await tester.pumpAndSettle();
      expect(find.byType(CasePage), findsOneWidget);
    });
  });
}
