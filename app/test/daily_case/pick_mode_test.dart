import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/share/share_grid.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/daily_case/view/widgets/debrief_panel.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// Pick mode: each card opens its own order sheet, orders cost minutes,
/// and the server sends back the results.
void main() {
  group('CaseView.fromJson', () {
    test('reads the mode, budget, menu and saved orders', () {
      final view = CaseView.fromJson(const {
        'id': 'c',
        'playId': 'p',
        'chiefComplaint': 'Belly pain',
        'vitals': {'HR': '98'},
        'tokens': 5,
        'mode': 'pick',
        'budget': 60,
        'cards': [
          {'type': 'labs', 'label': 'Labs'},
        ],
        'menu': [
          {
            'id': 'labs.cbc',
            'card': 'labs',
            'label': 'Blood count',
            'minutes': 3,
          },
        ],
        'progress': {
          'flipped': <String>[],
          'orders': [
            {
              'item': 'labs.cbc',
              'card': 'labs',
              'label': 'Blood count',
              'minutes': 3,
              'result': 'White cells 14.8.',
            },
          ],
          'wrong': 0,
          'nearMisses': 0,
        },
      });
      expect(view.isPick, isTrue);
      expect(view.budget, 60);
      expect(view.cards.single.finding, '');
      expect(view.menuFor(CardType.labs).single.minutes, 3);
      expect(view.progress?.orders.single.result, 'White cells 14.8.');
    });

    test('an older server without a mode plays flip mode', () {
      final view = CaseView.fromJson(const {
        'id': 'c',
        'playId': 'p',
        'chiefComplaint': 'Chest pain',
        'vitals': <String, String>{},
        'cards': [
          {'type': 'test', 'label': 'ECG', 'finding': 'ST elevation'},
        ],
      });
      expect(view.mode, CaseMode.flip);
      expect(view.menu, isEmpty);
    });
  });

  group('CaseBloc in pick mode', () {
    late FakeCaseRepository repository;

    setUp(() => repository = FakeCaseRepository(caseView: kTestPickCase));

    CaseState playing() =>
        const CaseState(status: CaseStatus.playing, caseView: kTestPickCase);

    blocTest<CaseBloc, CaseState>(
      'an order charges its minutes and shows the results',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) =>
          bloc.add(const ItemsOrdered(['labs.troponin', 'labs.cbc'])),
      verify: (bloc) {
        expect(repository.ordered, ['labs.troponin', 'labs.cbc']);
        expect(bloc.state.minutesUsed, 6);
        expect(bloc.state.minutesLeft, 24);
        expect(bloc.state.flipped, [CardType.labs]);
        expect(bloc.state.orders.first.result, contains('1,240'));
        expect(bloc.state.mood, PatientMood.talking);
        expect(bloc.state.ordering, isFalse);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'never sends an order past the minutes left',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) async {
        bloc.add(
          const ItemsOrdered(['imaging.echo', 'imaging.ct_chest', 'labs.cbc']),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ItemsOrdered(['imaging.cxr']));
      },
      verify: (bloc) {
        expect(repository.ordered, [
          'imaging.echo',
          'imaging.ct_chest',
          'labs.cbc',
        ]);
        expect(bloc.state.minutesLeft, 3);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'a failed order says so and charges nothing',
      build: () => CaseBloc(repository: repository..failOrders = true),
      seed: playing,
      act: (bloc) => bloc.add(const ItemsOrdered(['test.ecg'])),
      verify: (bloc) {
        expect(bloc.state.orderFailed, isTrue);
        expect(bloc.state.orders, isEmpty);
      },
    );

    blocTest<CaseBloc, CaseState>(
      'a card tap does nothing in pick mode',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) => bloc.add(const CardPlayed(CardType.labs)),
      expect: () => <CaseState>[],
    );

    blocTest<CaseBloc, CaseState>(
      'a call sends the orders so far',
      build: () => CaseBloc(repository: repository),
      seed: playing,
      act: (bloc) async {
        bloc.add(const ItemsOrdered(['test.ecg']));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const DiagnosisCalled('inferior stemi'));
      },
      verify: (_) => expect(repository.callOrders, [
        ['test.ecg'],
      ]),
    );

    blocTest<CaseBloc, CaseState>(
      'a reload picks up the saved orders',
      build: () => CaseBloc(
        repository: FakeCaseRepository(
          caseView: kTestPickCase.copyWithProgress(
            const CaseProgress(
              orders: [
                OrderResult(
                  item: 'test.ecg',
                  card: CardType.test,
                  label: 'ECG',
                  minutes: 4,
                  result: 'ST elevation.',
                ),
              ],
            ),
          ),
        ),
      ),
      act: (bloc) => bloc.add(const CaseRequested()),
      verify: (bloc) {
        expect(bloc.state.minutesLeft, 26);
        expect(bloc.state.flipped, [CardType.test]);
      },
    );
  });

  group('CasePage in pick mode', () {
    Future<CaseBloc> open(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(393, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bloc = CaseBloc(
        repository: FakeCaseRepository(caseView: kTestPickCase),
      )..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(const CasePage(showScene: false), bloc: bloc);
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets('shows the clock instead of tokens', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('clock')), findsOneWidget);
      expect(find.byKey(const Key('tokens')), findsNothing);
      expect(find.text('30 min'), findsOneWidget);
    });

    testWidgets('labs: tick tests, send them, read the slip', (tester) async {
      final bloc = await open(tester);
      await tester.tap(find.byKey(const Key('card-labs')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('order-hint')), findsOneWidget);

      await tester.tap(find.byKey(const Key('order-labs.troponin')));
      await tester.tap(find.byKey(const Key('order-labs.cbc')));
      await tester.pump();
      expect(find.text('Send to lab · 6 min'), findsOneWidget);
      await tester.tap(find.byKey(const Key('order-send')));
      await tester.pumpAndSettle();

      expect(bloc.state.minutesLeft, 24);
      expect(find.textContaining('1,240'), findsWidgets);
      await tester.tap(find.byKey(const Key('sheet-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finding-labs.troponin')), findsOneWidget);
      expect(find.byKey(const Key('card-labs-count')), findsOneWidget);
    });

    testWidgets('exam: tap a part of the body', (tester) async {
      final bloc = await open(tester);
      await tester.tap(find.byKey(const Key('card-exam')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('body-lungs')));
      await tester.pumpAndSettle();
      expect(bloc.state.orders.single.item, 'exam.lungs');
      expect(find.byKey(const Key('report-exam.lungs')), findsOneWidget);
    });

    testWidgets('history: ask a question and see the answer', (tester) async {
      final bloc = await open(tester);
      await tester.tap(find.byKey(const Key('card-history')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('order-history.onset')));
      await tester.pumpAndSettle();
      expect(bloc.state.minutesUsed, 2);
      expect(find.textContaining('shovelling snow'), findsWidgets);
    });

    testWidgets('tests: one tap does the test; scans need a confirm', (
      tester,
    ) async {
      final bloc = await open(tester);
      await tester.tap(find.byKey(const Key('card-test')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('order-test.ecg')));
      await tester.pumpAndSettle();
      expect(bloc.state.orders.single.item, 'test.ecg');
      await tester.tap(find.byKey(const Key('sheet-close')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('card-imaging')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('order-imaging.echo')));
      await tester.tap(find.byKey(const Key('order-imaging.ct_chest')));
      await tester.pump();
      // Picked, not ordered yet.
      expect(bloc.state.orders, hasLength(1));
      expect(find.text('Order · 24 min'), findsOneWidget);
      await tester.tap(find.byKey(const Key('order-send')));
      await tester.pumpAndSettle();
      expect(bloc.state.orders.map((order) => order.item), [
        'test.ecg',
        'imaging.echo',
        'imaging.ct_chest',
      ]);
      // 2 minutes left: the chest X-ray no longer fits.
      await tester.tap(find.byKey(const Key('order-imaging.cxr')));
      await tester.pump();
      expect(find.text('Pick scans to order'), findsOneWidget);
      expect(find.byKey(const Key('report-imaging.echo')), findsOneWidget);
    });
  });

  group('debrief and share in pick mode', () {
    const debrief = Debrief(
      diagnosis: 'Inferior STEMI',
      pearl: 'A pearl.',
      author: 'Dr. Test',
      score: 93,
      label: 'Sharp call',
      decidingChecks: ['ECG'],
      notRuledOut: ['Aortic dissection'],
      notNeeded: ['D-dimer'],
      minutes: 17,
    );

    test('says how long it took, what it left open and what it wasted', () {
      expect(DebriefPanel.workupLines(debrief, budget: 60), [
        'Workup: 17 of 60 min',
        "Didn't rule out: Aortic dissection",
        'Not needed: D-dimer',
      ]);
      expect(DebriefPanel.workupLines(kTestDebrief), isEmpty);
    });

    test('the share grid adds the minutes, never the orders', () {
      const state = CaseState(
        caseView: kTestPickCase,
        flipped: [CardType.labs, CardType.test],
      );
      final grid = ShareGrid.grid(state, debrief);
      expect(grid, startsWith('⬛⬛🟧⬛🟧 · 17 min\n'));
      expect(grid, isNot(contains('D-dimer')));
    });
  });
}
