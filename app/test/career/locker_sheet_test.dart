import 'package:app/career/view/locker_sheet.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/models/player_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  Future<void> pumpSheet(
    WidgetTester tester,
    FakeStatsRepository repository,
  ) async {
    final bloc = CaseBloc(repository: FakeCaseRepository());
    final stats = StatsCubit(repository: repository);
    addTearDown(bloc.close);
    addTearDown(stats.close);
    await stats.refresh();
    await tester.pumpWithBloc(
      const Scaffold(body: SingleChildScrollView(child: LockerSheet())),
      bloc: bloc,
      stats: stats,
    );
  }

  testWidgets('shows the stamp card and achievements with progress', (
    tester,
  ) async {
    await pumpSheet(tester, FakeStatsRepository());

    expect(find.text('4/12'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.bySemanticsLabel('Cardiology: stamped'), findsOneWidget);
    expect(find.bySemanticsLabel('Surgery: not yet'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('5/7'), findsOneWidget);
    expect(find.bySemanticsLabel('5 of 7'), findsOneWidget);
  });

  testWidgets('a new player sees an empty card', (tester) async {
    await pumpSheet(tester, FakeStatsRepository(stats: const PlayerStats()));
    expect(find.byKey(const Key('locker-sheet')), findsOneWidget);
    expect(find.text('0/0'), findsNWidgets(2));
  });

  test('every stamp the server sends has an icon', () {
    for (final stamp in kTestLocker.stamps) {
      expect(LockerSheet.stampIcons, contains(stamp.id));
    }
  });
}
