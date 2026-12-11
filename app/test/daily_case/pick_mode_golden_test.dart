@Tags(['golden'])
library;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// Goldens for a pick-mode case: the chart after a few orders, the order
/// sheets for labs and the exam, and the debrief's workup lines.
/// Update with: flutter test --tags golden --update-goldens
void main() {
  const pickDebrief = Debrief(
    diagnosis: 'Inferior STEMI',
    pearl: 'Inferior ST elevation with reciprocal changes is a STEMI.',
    author: 'Dr. Test',
    score: 99,
    label: 'Sharp call',
    decidingChecks: ['ECG'],
    notRuledOut: ['Aortic dissection'],
    notNeeded: ['D-dimer'],
    minutes: 11,
    xpGained: 99,
    career: kTestCareer,
  );

  Future<CaseBloc> open(WidgetTester tester, TestViewport viewport) async {
    tester.useViewport(viewport);
    final bloc = CaseBloc(
      repository: FakeCaseRepository(
        caseView: kTestPickCase,
        correctDebrief: pickDebrief,
      ),
    )..add(const CaseRequested());
    addTearDown(bloc.close);
    await tester.pumpWithBloc(
      const CasePage(showScene: false),
      bloc: bloc,
      images: true,
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  group('CasePage pick-mode goldens', () {
    for (final viewport in TestViewport.values) {
      testWidgets('orders in the chart at ${viewport.name}', (tester) async {
        final bloc = await open(tester, viewport);
        bloc.add(const ItemsOrdered(['history.onset', 'test.ecg']));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(CasePage),
          matchesGoldenFile('goldens/pick_chart_${viewport.name}.png'),
        );
      });

      testWidgets('lab slip at ${viewport.name}', (tester) async {
        final bloc = await open(tester, viewport);
        bloc.add(const ItemsOrdered(['labs.troponin']));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('card-labs')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('order-labs.cbc')));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/pick_labs_${viewport.name}.png'),
        );
      });

      testWidgets('body map at ${viewport.name}', (tester) async {
        final bloc = await open(tester, viewport);
        bloc.add(const ItemsOrdered(['exam.general', 'exam.heart']));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('card-exam')));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/pick_exam_${viewport.name}.png'),
        );
      });

      testWidgets('debrief at ${viewport.name}', (tester) async {
        final bloc = await open(tester, viewport);
        bloc.add(const ItemsOrdered(['history.onset', 'test.ecg']));
        await tester.pumpAndSettle();
        bloc.add(const DiagnosisCalled('inferior stemi'));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(CasePage),
          matchesGoldenFile('goldens/pick_debrief_${viewport.name}.png'),
        );
      });
    }
  });
}
