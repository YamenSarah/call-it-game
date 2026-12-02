@Tags(['golden'])
library;

import 'dart:math' as math;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/office_game.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/ui_scale.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// The office scene itself at 1x, and the office page layout at every
/// viewport (with the scene swapped out, as for the case page).
/// Update with: flutter test --tags golden --update-goldens
void main() {
  // The room at rest: reduced motion, so the intern stands on the rug.
  final atRest = OfficeCubit()..entered(reducedMotion: true);
  testGolden(
    'intern office scene',
    (game, tester) async {
      // The images load for real, so wait for onLoad, not just a frame.
      await game.loaded;
      await game.ready();
      game.update(0);
      await game.ready();
    },
    game: OfficeGame(officeCubit: atRest),
    size: Vector2(OfficeGame.logicalWidth, OfficeGame.logicalHeight),
    goldenFile: 'goldens/office_scene.png',
  );

  // Mid-scene: the senior resident has walked in and is talking.
  final preRounds = OfficeCubit(scenario: IntroScenario.preRounds)
    ..entered(reducedMotion: false);
  testGolden(
    'an opening scene with a visitor and a speech bubble',
    (game, tester) async {
      await game.loaded;
      await game.ready();
      for (var i = 0; i < 110; i++) {
        game.update(0.05);
        if (i % 4 == 0) {
          await Future<void>.delayed(Duration.zero);
          await game.ready();
        }
      }
    },
    game: OfficeGame(officeCubit: preRounds, random: math.Random(1)),
    size: Vector2(OfficeGame.logicalWidth, OfficeGame.logicalHeight),
    goldenFile: 'goldens/office_scene_intro.png',
  );

  group('OfficePage goldens', () {
    for (final viewport in TestViewport.values) {
      testWidgets("with today's case at ${viewport.name}", (tester) async {
        tester.useViewport(viewport);
        final bloc = CaseBloc(repository: FakeCaseRepository())
          ..add(const CaseRequested());
        addTearDown(bloc.close);

        final stats = StatsCubit(repository: FakeStatsRepository());
        addTearDown(stats.close);

        await tester.pumpWithBloc(
          const OfficePage(showScene: false),
          bloc: bloc,
          stats: stats,
          images: true,
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(OfficePage),
          matchesGoldenFile('goldens/office_page_${viewport.name}.png'),
        );

        // After the scene: its caption stays on the banner.
        await tester.tap(find.byKey(const Key('skip-scene')));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(OfficePage),
          matchesGoldenFile('goldens/office_page_idle_${viewport.name}.png'),
        );
      });
    }

    // A big desktop window: the same layout, drawn 1.5x larger (UiScale).
    testWidgets('on a large desktop window', (tester) async {
      tester.view
        ..physicalSize = const Size(1920, 960)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: bloc,
        images: true,
      );
      await tester.pumpAndSettle();
      expect(UiScale.of(const Size(1920, 960)), 1.5);
      expect(UiScale.of(const Size(1366, 657)), 1);
      expect(UiScale.of(const Size(2560, 1300)), 2);
      expect(UiScale.of(const Size(844, 340)), 1);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/office_page_desktop.png'),
      );
    });
  });
}
