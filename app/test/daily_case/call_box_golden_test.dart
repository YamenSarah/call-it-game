@Tags(['golden'])
library;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// The call box with its suggestion list open, at every viewport.
/// Update with: flutter test --tags golden --update-goldens
void main() {
  group('CallBox suggestion goldens', () {
    for (final viewport in TestViewport.values) {
      testWidgets('suggestions at ${viewport.name}', (tester) async {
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
        await tester.enterText(find.byKey(const Key('call-input')), 'inf');
        await tester.pumpAndSettle();

        // The list is an overlay above the page, so capture the whole app.
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/call_box_suggestions_${viewport.name}.png',
          ),
        );
      });
    }
  });
}
