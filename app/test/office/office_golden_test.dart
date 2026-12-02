@Tags(['golden'])
library;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/office/office_game.dart';
import 'package:app/office/view/office_page.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// The office scene itself at 1x, and the office page layout at every
/// viewport (with the scene swapped out, as for the case page).
/// Update with: flutter test --tags golden --update-goldens
void main() {
  testGolden(
    'intern office scene',
    (game, tester) async {
      // The images load for real, so wait for onLoad, not just a frame.
      await game.loaded;
      await game.ready();
      game.update(0.5);
    },
    game: OfficeGame(onPropOpened: (_) {}),
    size: Vector2(OfficeGame.logicalWidth, OfficeGame.logicalHeight),
    goldenFile: 'goldens/office_scene.png',
  );

  group('OfficePage goldens', () {
    for (final viewport in TestViewport.values) {
      testWidgets("with today's case at ${viewport.name}", (tester) async {
        tester.useViewport(viewport);
        final bloc = CaseBloc(repository: FakeCaseRepository())
          ..add(const CaseRequested());
        addTearDown(bloc.close);

        await tester.pumpWithBloc(
          const OfficePage(showScene: false),
          bloc: bloc,
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(OfficePage),
          matchesGoldenFile('goldens/office_page_${viewport.name}.png'),
        );
      });
    }
  });
}
