import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/menu/view/splash_page.dart';
import 'package:app/menu/view/title_page.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/ui/widgets/game_logo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  CaseBloc loadedCase() {
    final bloc = CaseBloc(repository: FakeCaseRepository())
      ..add(const CaseRequested());
    addTearDown(bloc.close);
    return bloc;
  }

  // The logo's pulse line never stops, so these tests pump for a set time
  // instead of waiting for the screen to settle.
  const fade = Duration(milliseconds: 600);

  group(SplashPage, () {
    testWidgets('shows the logo, then moves on to the title menu', (
      tester,
    ) async {
      await tester.pumpWithBloc(
        const SplashPage(showScene: false),
        bloc: loadedCase(),
      );
      expect(find.byKey(const Key('splash')), findsOneWidget);
      expect(find.byType(GameLogo), findsOneWidget);

      await tester.pump(SplashPage.hold - const Duration(milliseconds: 100));
      expect(find.byType(TitlePage), findsNothing);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byType(TitlePage), findsOneWidget);
      expect(find.byType(SplashPage), findsNothing);
    });

    testWidgets('a tap skips the wait, and the timer does not fire again', (
      tester,
    ) async {
      await tester.pumpWithBloc(
        const SplashPage(showScene: false),
        bloc: loadedCase(),
      );
      await tester.tap(find.byKey(const Key('splash')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byType(TitlePage), findsOneWidget);

      await tester.pump(SplashPage.hold);
      await tester.pump(fade);
      expect(find.byType(TitlePage), findsOneWidget);
    });
  });

  group(TitlePage, () {
    testWidgets('Start shift opens the office', (tester) async {
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: loadedCase(),
      );
      await tester.tap(find.byKey(const Key('start-shift')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);

      expect(find.byType(OfficePage), findsOneWidget);
      expect(find.byType(TitlePage), findsNothing);
    });

    testWidgets('a new player is welcomed before the office', (tester) async {
      final settings = SettingsCubit(repository: MemorySettingsRepository());
      addTearDown(settings.close);
      await tester.runAsync(settings.load);
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: loadedCase(),
        settings: settings,
      );
      await tester.tap(find.byKey(const Key('start-shift')));
      await tester.pump();
      await tester.pump(fade);
      expect(find.byKey(const Key('welcome-sheet')), findsOneWidget);
      expect(find.byType(OfficePage), findsNothing);

      await tester.tap(find.byKey(const Key('welcome-start')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byKey(const Key('welcome-sheet')), findsNothing);
      expect(find.byType(OfficePage), findsOneWidget);
      expect(settings.state.welcomeSeen, isTrue);
    });

    testWidgets('How to play and Settings open their sheets', (tester) async {
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: loadedCase(),
      );

      for (final (button, sheet) in const [
        ('menu-how-to-play', 'how-to-play'),
        ('menu-settings', 'settings-sheet'),
      ]) {
        await tester.tap(find.byKey(Key(button)));
        await tester.pump();
        await tester.pump(fade);
        expect(find.byKey(Key(sheet)), findsOneWidget, reason: button);

        await tester.tap(find.byKey(const Key('sheet-close')));
        await tester.pump();
        await tester.pump(fade);
        expect(find.byKey(Key(sheet)), findsNothing, reason: button);
      }
      // Nothing to replay from the title screen.
      expect(find.byKey(const Key('play-next-scene')), findsNothing);
    });
  });
}
