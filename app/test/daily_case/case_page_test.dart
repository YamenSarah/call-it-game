import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/ui/share/native_share.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// The token and heart meters in the case header.
void expectMeters(
  WidgetTester tester, {
  required int tokens,
  required int hearts,
}) {
  expect(
    tester.widget<TokenMeter>(find.byKey(const Key('tokens'))).tokens,
    tokens,
  );
  expect(
    tester.widget<HeartMeter>(find.byKey(const Key('hearts'))).hearts,
    hearts,
  );
}

void main() {
  group(CasePage, () {
    // Create blocs inside the test body, not in setUp: testWidgets runs in a
    // fake-async zone, and a bloc made outside it processes events where
    // pump() can't flush them.
    Future<CaseBloc> pumpCase(WidgetTester tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(const CasePage(showScene: false), bloc: bloc);
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets('tapping a card shows its finding and spends a token', (
      tester,
    ) async {
      await pumpCase(tester);

      expectMeters(tester, tokens: 5, hearts: 3);
      await tester.tap(find.byKey(const Key('card-labs')));
      await tester.pumpAndSettle();

      expect(find.text('Troponin 1,240 ng/L.'), findsOneWidget);
      expectMeters(tester, tokens: 4, hearts: 3);
    });

    testWidgets('cards can be played from the keyboard', (tester) async {
      await pumpCase(tester);

      // Tab walks the cards in order; Enter or Space plays the focused one.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(kTestCase.cards.first.finding), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expectMeters(tester, tokens: 3, hearts: 3);
    });

    testWidgets('a correct call shows the debrief', (tester) async {
      await pumpCase(tester);

      await tester.enterText(
        find.byKey(const Key('call-input')),
        'inferior STEMI',
      );
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('debrief')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('score'))).data, '85');
    });
    Future<void> call(WidgetTester tester, String answer) async {
      await tester.enterText(find.byKey(const Key('call-input')), answer);
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();
    }

    testWidgets('a near miss asks for more specificity and keeps hearts', (
      tester,
    ) async {
      await pumpCase(tester);

      await call(tester, 'ACS');

      expect(find.byKey(const Key('call-feedback-nearMiss')), findsOneWidget);
      expect(find.text('“ACS” is close. Be more specific.'), findsOneWidget);
      expectMeters(tester, tokens: 5, hearts: 3);
    });

    testWidgets('a wrong call says a heart was lost', (tester) async {
      await pumpCase(tester);

      await call(tester, 'pneumonia');
      expect(
        find.text('“pneumonia” isn’t it. You lost a heart, 2 hearts left.'),
        findsOneWidget,
      );

      await call(tester, 'pericarditis');
      expect(
        find.text('“pericarditis” isn’t it. You lost a heart, 1 heart left.'),
        findsOneWidget,
      );
    });

    testWidgets('three wrong calls end with a transferred debrief', (
      tester,
    ) async {
      await pumpCase(tester);

      for (final answer in ['pneumonia', 'pericarditis', 'gerd']) {
        await call(tester, answer);
      }

      expect(find.text('Transferred'), findsOneWidget);
      expect(find.text('Lost 3 hearts'), findsOneWidget);
      expect(find.text('⬛⬛⬛⬛⬛\n🤍🤍🤍 0 · Transferred'), findsOneWidget);
    });

    testWidgets('the debrief still says what the patient came in with', (
      tester,
    ) async {
      await pumpCase(tester);
      await tester.enterText(
        find.byKey(const Key('call-input')),
        'inferior STEMI',
      );
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('debrief')),
          matching: find.text(kTestCase.chiefComplaint),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the debrief shows label, hearts lost and the share grid', (
      tester,
    ) async {
      await pumpCase(tester);
      await tester.tap(find.byKey(const Key('card-labs')));
      await tester.pumpAndSettle();
      await call(tester, 'acs');
      await call(tester, 'pneumonia');
      await call(tester, 'inferior STEMI');

      expect(find.text('Sharp call'), findsOneWidget);
      expect(find.text('Lost 1 heart · 1 near miss'), findsOneWidget);
      expect(find.text('⬛⬛🟧⬛⬛\n❤️❤️🤍 85 · Sharp call'), findsOneWidget);
      expect(find.text('Deciding check: ECG'), findsOneWidget);
    });

    testWidgets('share copies the grid text to the clipboard', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpCase(tester);
      await call(tester, 'inferior stemi');

      await tester.tap(find.byKey(const Key('share-button')));
      await tester.pumpAndSettle();

      expect(copied, hasLength(1));
      expect(copied.single, startsWith('Call It · '));
      expect(copied.single, endsWith('⬛⬛⬛⬛⬛\n❤️❤️❤️ 85 · Sharp call'));
      expect(find.text('Copied. Paste it in your group chat.'), findsOneWidget);
    });

    testWidgets('share opens the share sheet with the game link on phones', (
      tester,
    ) async {
      final shared = <(String, bool)>[];
      NativeShare.override = (text, {withGameLink = false}) async {
        shared.add((text, withGameLink));
        return ShareOutcome.shared;
      };
      addTearDown(() => NativeShare.override = null);
      await pumpCase(tester);
      await call(tester, 'inferior stemi');

      await tester.tap(find.byKey(const Key('share-button')));
      await tester.pumpAndSettle();

      expect(shared, hasLength(1));
      expect(shared.single.$1, endsWith('⬛⬛⬛⬛⬛\n❤️❤️❤️ 85 · Sharp call'));
      expect(shared.single.$2, isTrue);
      expect(find.text('Copied. Paste it in your group chat.'), findsNothing);
    });
  });
}
