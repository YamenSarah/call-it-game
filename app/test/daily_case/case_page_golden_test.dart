@Tags(['golden'])
library;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// Goldens for the case screen at every viewport, with real fonts (see
/// test/flutter_test_config.dart) so a reviewer can read them.
/// Update with: flutter test --tags golden --update-goldens
void main() {
  group('CasePage goldens', () {
    for (final viewport in TestViewport.values) {
      testWidgets('mid-case at ${viewport.name}', (tester) async {
        tester.useViewport(viewport);
        final bloc = CaseBloc(repository: FakeCaseRepository())
          ..add(const CaseRequested());
        addTearDown(bloc.close);

        await tester.pumpWithBloc(
          const CasePage(showScene: false),
          bloc: bloc,
          images: true,
        );
        await tester.pumpAndSettle();
        bloc
          ..add(const CardPlayed(CardType.history))
          ..add(const CardPlayed(CardType.test));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(CasePage),
          matchesGoldenFile('goldens/case_page_${viewport.name}.png'),
        );
      });

      testWidgets('wrong call feedback at ${viewport.name}', (tester) async {
        tester.useViewport(viewport);
        final bloc = CaseBloc(repository: FakeCaseRepository())
          ..add(const CaseRequested());
        addTearDown(bloc.close);

        await tester.pumpWithBloc(
          const CasePage(showScene: false),
          bloc: bloc,
          images: true,
        );
        await tester.pumpAndSettle();
        bloc
          ..add(const CardPlayed(CardType.history))
          ..add(const DiagnosisCalled('pneumonia'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(CasePage),
          matchesGoldenFile('goldens/case_page_wrong_${viewport.name}.png'),
        );
      });

      testWidgets('debrief at ${viewport.name}', (tester) async {
        tester.useViewport(viewport);
        final bloc = CaseBloc(repository: FakeCaseRepository())
          ..add(const CaseRequested());
        addTearDown(bloc.close);

        await tester.pumpWithBloc(
          const CasePage(showScene: false),
          bloc: bloc,
          images: true,
        );
        await tester.pumpAndSettle();
        bloc
          ..add(const CardPlayed(CardType.labs))
          ..add(const DiagnosisCalled('acs'));
        await tester.pumpAndSettle();
        bloc.add(const DiagnosisCalled('inferior stemi'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(CasePage),
          matchesGoldenFile('goldens/case_page_debrief_${viewport.name}.png'),
        );
      });
    }
  });
}
