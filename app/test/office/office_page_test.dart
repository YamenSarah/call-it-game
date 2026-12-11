import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group(OfficePage, () {
    // Create blocs inside the test body (see case_page_test.dart).
    CaseBloc loadedCase() {
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      return bloc;
    }

    testWidgets('shows the chief complaint and opens the case', (tester) async {
      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
      );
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
      final button = tester.widget<PixelButton>(
        find.byKey(const Key('open-case')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('plays the opening scene once, with a way to skip it', (
      tester,
    ) async {
      final office = OfficeCubit();
      addTearDown(office.close);
      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        office: office,
      );
      await tester.pumpAndSettle();

      expect(office.state.phase, OfficePhase.intro);
      expect(find.textContaining('3:02 A.M.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('skip-scene')));
      await tester.pumpAndSettle();
      expect(office.state.phase, OfficePhase.idle);
      expect(find.byKey(const Key('skip-scene')), findsNothing);
      expect(find.text(office.state.scenario.caption), findsOneWidget);
    });

    testWidgets('a new player gets the tour once, before the opening scene', (
      tester,
    ) async {
      final office = OfficeCubit();
      final repository = MemorySettingsRepository();
      final settings = SettingsCubit(repository: repository);
      addTearDown(office.close);
      addTearDown(settings.close);
      await tester.runAsync(settings.load);

      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        office: office,
        settings: settings,
      );
      await tester.pumpAndSettle();
      // The scene waits for the tour.
      expect(find.byKey(const Key('tour-sheet')), findsOneWidget);
      expect(find.text('One patient a day'), findsOneWidget);
      expect(office.state.phase, OfficePhase.closed);
      expect(find.byKey(const Key('skip-scene')), findsNothing);

      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();
      expect(find.text('Climb the ladder'), findsOneWidget);
      expect(find.text('You’re MS3 · 360 XP to Intern'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tour-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-sheet')), findsNothing);
      expect(settings.state.tourSeen, isTrue);
      expect(repository.values[Setting.tourSeen], isTrue);
      // Then the opening scene plays.
      expect(office.state.phase, OfficePhase.intro);
      await tester.tap(find.byKey(const Key('skip-scene')));
      await tester.pumpAndSettle();

      // How to play brings it back.
      await tester.tap(find.byKey(const Key('tab-help')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('replay-tour')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-sheet')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('tour-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('Start your shift'), findsOneWidget);
      expect(find.byKey(const Key('tour-skip')), findsNothing);
      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-sheet')), findsNothing);
    });

    testWidgets('a player who has seen the tour does not get it again', (
      tester,
    ) async {
      final repository = MemorySettingsRepository(reducedMotion: true);
      await repository.save(Setting.tourSeen, value: true);
      final settings = SettingsCubit(repository: repository);
      addTearDown(settings.close);
      await tester.runAsync(settings.load);

      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        settings: settings,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-sheet')), findsNothing);
    });

    testWidgets('reduced motion skips the opening scene', (tester) async {
      final office = OfficeCubit();
      final repository = MemorySettingsRepository(reducedMotion: true);
      await repository.save(Setting.tourSeen, value: true);
      final settings = SettingsCubit(repository: repository);
      addTearDown(office.close);
      addTearDown(settings.close);
      await tester.runAsync(settings.load);

      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        office: office,
        settings: settings,
      );
      await tester.pumpAndSettle();

      expect(office.state.phase, OfficePhase.idle);
      expect(office.state.reducedMotion, isTrue);
    });

    testWidgets('shows the rank and streak and opens each tab’s sheet', (
      tester,
    ) async {
      final stats = StatsCubit(repository: FakeStatsRepository());
      addTearDown(stats.close);
      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        stats: stats,
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('streak-chip')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('rank-chip')),
          matching: find.text('MS3'),
        ),
        findsOneWidget,
      );

      for (final (tab, sheet) in const [
        ('league', 'league-sheet'),
        ('stats', 'stats-sheet'),
        ('locker', 'locker-sheet'),
        ('help', 'how-to-play'),
        ('settings', 'settings-sheet'),
      ]) {
        await tester.tap(find.byKey(Key('tab-$tab')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(sheet)), findsOneWidget, reason: tab);
        await tester.tap(find.byKey(const Key('sheet-close')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(sheet)), findsNothing, reason: tab);
      }
    });

    testWidgets('settings can replay a scene and turn motion off', (
      tester,
    ) async {
      final office = OfficeCubit();
      addTearDown(office.close);
      await tester.pumpWithBloc(
        const OfficePage(showScene: false),
        bloc: loadedCase(),
        office: office,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('skip-scene')));
      await tester.pumpAndSettle();
      final first = office.state.scenario;

      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play-next-scene')));
      await tester.pumpAndSettle();
      expect(office.state.phase, OfficePhase.intro);
      expect(office.state.scenario, first.next);

      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reduced-motion')));
      await tester.pumpAndSettle();
      expect(office.state.reducedMotion, isTrue);
      expect(office.state.phase, OfficePhase.idle);
    });
  });
}
