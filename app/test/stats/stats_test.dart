import 'dart:convert';

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/data/stats_repository.dart';
import 'package:app/stats/models/player_stats.dart';
import 'package:app/stats/view/stats_sheet.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group(HttpStatsRepository, () {
    test('reads GET /api/me/stats for the local date', () async {
      late Uri requested;
      final repository = HttpStatsRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode({
              'played': 12,
              'solved': 10,
              'solveRate': 83,
              'averageScore': 71,
              'labels': {
                'Sharp call': 4,
                'Solid workup': 4,
                'Got there': 2,
                'Transferred': 2,
              },
              'streak': {'current': 5, 'best': 9, 'callOutAvailable': true},
              'career': {
                'xp': 640,
                'rank': {
                  'id': 'ms3',
                  'name': 'MS3',
                  'xp': 0,
                  'office': 'Student workroom',
                },
                'next': {
                  'id': 'intern',
                  'name': 'Intern',
                  'xp': 1000,
                  'office': 'Intern workroom',
                },
              },
              'locker': {
                'stamps': [
                  for (final stamp in kTestLocker.stamps)
                    {
                      'id': stamp.id,
                      'name': stamp.name,
                      'earned': stamp.earned,
                    },
                ],
                'achievements': [
                  for (final a in kTestLocker.achievements)
                    {
                      'id': a.id,
                      'name': a.name,
                      'goal': a.goal,
                      'target': a.target,
                      'progress': a.progress,
                      'earned': a.earned,
                    },
                ],
              },
            }),
            200,
          );
        }),
      );

      expect(await repository.fetch(DateTime(2026, 12, 2, 23, 30)), kTestStats);
      expect(
        requested.toString(),
        'http://localhost:8080/api/me/stats?date=2026-12-02',
      );
    });

    test('a new player with nothing counted yet is all zeros', () async {
      final repository = HttpStatsRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(await repository.fetch(DateTime(2026)), const PlayerStats());
    });

    test('throws on an error status', () async {
      final repository = HttpStatsRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((_) async => http.Response('nope', 503)),
      );
      await expectLater(
        repository.fetch(DateTime(2026)),
        throwsA(isA<StatsRepositoryException>()),
      );
    });
  });

  group(StatsCubit, () {
    blocTest<StatsCubit, StatsState>(
      'loads the stats for today',
      build: () => StatsCubit(repository: FakeStatsRepository()),
      act: (cubit) => cubit.refresh(),
      expect: () => const [
        StatsState(status: StatsStatus.loading),
        StatsState(status: StatsStatus.ready, stats: kTestStats),
      ],
    );

    test('keeps the last stats when a refresh fails', () async {
      final repository = FakeStatsRepository();
      final cubit = StatsCubit(repository: repository);
      addTearDown(cubit.close);

      await cubit.refresh();
      repository.fail = true;
      await cubit.refresh();
      expect(
        cubit.state,
        const StatsState(status: StatsStatus.failure, stats: kTestStats),
      );
    });

    test('does not fetch twice at once', () async {
      final repository = FakeStatsRepository();
      final cubit = StatsCubit(repository: repository);
      addTearDown(cubit.close);
      await Future.wait([cubit.refresh(), cubit.refresh()]);
      expect(repository.fetches, 1);
    });
  });

  group(StatsSheet, () {
    Future<StatsCubit> pumpSheet(
      WidgetTester tester,
      FakeStatsRepository repository,
    ) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      final stats = StatsCubit(repository: repository);
      addTearDown(bloc.close);
      addTearDown(stats.close);
      await stats.refresh();
      await tester.pumpWithBloc(
        const Scaffold(body: SingleChildScrollView(child: StatsSheet())),
        bloc: bloc,
        stats: stats,
      );
      return stats;
    }

    testWidgets('shows the streak, the totals and how cases went', (
      tester,
    ) async {
      await pumpSheet(tester, FakeStatsRepository());

      expect(find.text('5-shift streak'), findsOneWidget);
      expect(find.textContaining('Best 9'), findsOneWidget);
      expect(find.textContaining('Call-out ready'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('83%'), findsOneWidget);
      expect(find.text('71'), findsOneWidget);
      for (final label in StatsSheet.labelOrder) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('a new player gets a prompt, not empty bars', (tester) async {
      await pumpSheet(tester, FakeStatsRepository(stats: const PlayerStats()));

      expect(find.text('0-shift streak'), findsOneWidget);
      expect(find.textContaining('Finish today’s case'), findsOneWidget);
      expect(find.text('Sharp call'), findsNothing);
    });

    testWidgets('says so when the server can’t be reached', (tester) async {
      await pumpSheet(tester, FakeStatsRepository(fail: true));
      expect(find.textContaining('Couldn’t reach the server'), findsOneWidget);
    });
  });
}
