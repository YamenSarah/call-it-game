@Tags(['golden'])
library;

import 'package:app/career/view/locker_sheet.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/league/view/league_sheet.dart';
import 'package:app/menu/view/how_to_play_sheet.dart';
import 'package:app/menu/view/splash_page.dart';
import 'package:app/menu/view/title_page.dart';
import 'package:app/menu/view/tour_sheet.dart';
import 'package:app/menu/view/welcome_sheet.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/view/stats_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// The splash screen, the title menu and the four sheets at every viewport.
/// Update with: flutter test --tags golden --update-goldens
void main() {
  final sheets = <String, Future<void> Function(BuildContext)>{
    'how_to_play': HowToPlaySheet.show,
    'league': LeagueSheet.show,
    // A player in no league yet: the form to start one.
    'league_start': LeagueSheet.show,
    'stats': StatsSheet.show,
    'locker': LockerSheet.show,
    'tour': TourSheet.show,
    'welcome': WelcomeSheet.show,
    'settings': SettingsSheet.show,
    // Staging's build: the debug tools at the bottom, a patient picked.
    'settings_staging': SettingsSheet.show,
  };

  CaseBloc caseBloc() {
    final bloc = CaseBloc(repository: FakeCaseRepository());
    addTearDown(bloc.close);
    return bloc;
  }

  for (final viewport in TestViewport.values) {
    testWidgets('splash at ${viewport.name}', (tester) async {
      tester
        ..useViewport(viewport)
        ..stillFrames();
      await tester.pumpWithBloc(
        const SplashPage(showScene: false),
        bloc: caseBloc(),
      );
      await tester.pump();

      await expectLater(
        find.byType(SplashPage),
        matchesGoldenFile('goldens/splash_${viewport.name}.png'),
      );
      // Let the splash timer run out so the test ends with none pending.
      await tester.pump(SplashPage.hold);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('title menu at ${viewport.name}', (tester) async {
      tester
        ..useViewport(viewport)
        ..stillFrames();
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: caseBloc(),
        images: true,
      );
      await tester.pump();

      await expectLater(
        find.byType(TitlePage),
        matchesGoldenFile('goldens/title_${viewport.name}.png'),
      );
    });

    for (final MapEntry(key: name, value: open) in sheets.entries) {
      testWidgets('$name sheet at ${viewport.name}', (tester) async {
        tester.useViewport(viewport);
        final stats = StatsCubit(repository: FakeStatsRepository());
        addTearDown(stats.close);
        await stats.refresh();
        final leagues = LeagueCubit(
          repository: FakeLeagueRepository(
            leagues: name == 'league' ? kTestLeagues : const [],
          ),
        );
        addTearDown(leagues.close);
        final debug = DebugCubit(enabled: name == 'settings_staging');
        addTearDown(debug.close);
        if (debug.enabled) debug.nextPatient();
        await tester.pumpWithBloc(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => open(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          bloc: caseBloc(),
          stats: stats,
          leagues: leagues,
          debug: debug,
          images: true,
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/sheet_${name}_${viewport.name}.png'),
        );
      });
    }
  }
}

extension on WidgetTester {
  /// Turns animations off, as the "reduce motion" system setting does, so
  /// the logo's pulse line is drawn whole and the frame is the same every
  /// run.
  void stillFrames() {
    platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
}
