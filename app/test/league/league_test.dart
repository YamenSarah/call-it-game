import 'dart:convert';

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/league/data/league_repository.dart';
import 'package:app/league/models/league.dart';
import 'package:app/league/view/league_sheet.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  group(HttpLeagueRepository, () {
    late List<http.Request> requests;
    late Map<String, http.Response Function(http.Request)> routes;

    HttpLeagueRepository repository() => HttpLeagueRepository(
      baseUri: Uri.parse('http://localhost:8080/'),
      client: MockClient((request) async {
        requests.add(request);
        final key = '${request.method} ${request.url.path}';
        final route = routes[key];
        return route == null ? http.Response('', 404) : route(request);
      }),
    );

    setUp(() {
      requests = [];
      routes = {};
    });

    test('lists, creates, joins and leaves', () async {
      routes['GET /api/leagues'] = (_) => http.Response(
        jsonEncode({
          'leagues': [
            {
              'code': 'K7QM2X',
              'name': 'Night float',
              'members': 4,
              'you': 'Sam',
            },
          ],
        }),
        200,
      );
      routes['POST /api/leagues'] = (request) => http.Response(
        jsonEncode({
          'code': 'N3WL3G',
          'name': 'Wards',
          'members': 1,
          'you': 'Sam',
        }),
        201,
      );
      routes['POST /api/leagues/join'] = (request) => http.Response(
        jsonEncode({
          'code': 'K7QM2X',
          'name': 'Night float',
          'members': 5,
          'you': 'Lee',
        }),
        200,
      );
      routes['DELETE /api/leagues/K7QM2X/membership'] = (_) =>
          http.Response('', 204);
      final repo = repository();

      expect(await repo.mine(), [kTestLeagues.first]);
      expect(
        await repo.create(name: 'Wards', you: 'Sam'),
        const League(code: 'N3WL3G', name: 'Wards', members: 1, you: 'Sam'),
      );
      expect(jsonDecode(requests.last.body), {
        'name': 'Wards',
        'displayName': 'Sam',
      });
      expect((await repo.join(code: 'k7qm2x', you: 'Lee')).members, 5);
      expect(jsonDecode(requests.last.body), {
        'code': 'k7qm2x',
        'displayName': 'Lee',
      });
      await repo.leave('K7QM2X');
      expect(requests.last.method, 'DELETE');
    });

    test('reads a board for the period and local date', () async {
      routes['GET /api/leagues/K7QM2X/board'] = (_) => http.Response(
        jsonEncode({
          'league': {'code': 'K7QM2X', 'name': 'Night float', 'members': 2},
          'period': 'week',
          'from': '2026-11-30',
          'to': '2026-12-02',
          'rows': [
            {
              'rank': 1,
              'name': 'Dr. Lee',
              'score': 92,
              'played': 1,
              'solved': 1,
              'you': false,
            },
            {
              'rank': 2,
              'name': 'Sam',
              'score': 85,
              'played': 1,
              'solved': 1,
              'you': true,
            },
          ],
        }),
        200,
      );
      final board = await repository().board(
        'K7QM2X',
        LeaguePeriod.week,
        DateTime(2026, 12, 2, 23, 30),
      );
      expect(
        requests.single.url.toString(),
        'http://localhost:8080/api/leagues/K7QM2X/board?period=week&date=2026-12-02',
      );
      expect(board.period, LeaguePeriod.week);
      expect(board.rows, kTestBoardRows.take(2).toList());
    });

    test('carries the server’s reason on an error', () async {
      routes['POST /api/leagues/join'] = (_) =>
          http.Response(jsonEncode({'error': 'This league is full'}), 409);
      await expectLater(
        repository().join(code: 'K7QM2X', you: 'Lee'),
        throwsA(
          isA<LeagueRepositoryException>()
              .having((e) => e.statusCode, 'status', 409)
              .having((e) => e.message, 'message', 'This league is full'),
        ),
      );
    });

    test('makes invite links on the game’s own address', () {
      expect(
        HttpLeagueRepository(
          baseUri: Uri.parse('https://call-it.example/some/page'),
        ).inviteLink('K7QM2X').toString(),
        'https://call-it.example/?league=K7QM2X',
      );
    });
  });

  group(LeagueCubit, () {
    blocTest<LeagueCubit, LeagueState>(
      'loads the leagues and the first one’s board',
      build: () =>
          LeagueCubit(repository: FakeLeagueRepository(leagues: kTestLeagues)),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.status, LeagueStatus.ready);
        expect(cubit.state.selected, 'K7QM2X');
        expect(cubit.state.board?.rows, kTestBoardRows);
        expect(cubit.state.lastName, 'Sam');
      },
    );

    test('switches league and period, fetching each board', () async {
      final repo = FakeLeagueRepository(leagues: kTestLeagues);
      final cubit = LeagueCubit(repository: repo);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.select('P3RT9Z');
      await cubit.choosePeriod(LeaguePeriod.all);
      expect(repo.requests, [
        'mine',
        'board K7QM2X day',
        'board P3RT9Z day',
        'board P3RT9Z all',
      ]);
      expect(cubit.state.board?.code, 'P3RT9Z');
      expect(cubit.state.board?.period, LeaguePeriod.all);
    });

    test('previews an invite, joins it and shows its board', () async {
      final repo = FakeLeagueRepository();
      final cubit = LeagueCubit(repository: repo, inviteCode: 'h8vw4n');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.invite?.name, 'MS3s');
      expect(await cubit.join(you: 'Lee'), isTrue);
      expect(cubit.state.inviteCode, isNull);
      expect(cubit.state.selectedLeague?.name, 'MS3s');
      expect(cubit.state.board?.code, 'H8VW4N');
    });

    test('an invite still shows when the league list fails', () async {
      final cubit = LeagueCubit(
        repository: FakeLeagueRepository(failList: true),
        inviteCode: 'H8VW4N',
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, LeagueStatus.failure);
      expect(cubit.state.invite?.name, 'MS3s');
    });

    test('an invite to a league the player is in just shows it', () async {
      final repo = FakeLeagueRepository(leagues: kTestLeagues);
      final cubit = LeagueCubit(repository: repo, inviteCode: 'p3r-t9z');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.inviteCode, isNull);
      expect(cubit.state.selected, 'P3RT9Z');
      expect(repo.requests, isNot(contains(startsWith('preview'))));
    });

    test('a dead invite becomes an error, not a stuck sheet', () async {
      final cubit = LeagueCubit(
        repository: FakeLeagueRepository(),
        inviteCode: 'ZZZZZZ',
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.inviteCode, isNull);
      expect(cubit.state.error, 'No league with that invite code');
    });

    test('leaving shows the next league', () async {
      final cubit = LeagueCubit(
        repository: FakeLeagueRepository(leagues: kTestLeagues),
      );
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.leave('K7QM2X');
      expect(cubit.state.leagues.map((league) => league.code), ['P3RT9Z']);
      expect(cubit.state.selected, 'P3RT9Z');
    });

    test('a failed create keeps the form and says why', () async {
      final cubit = LeagueCubit(repository: FakeLeagueRepository(fail: true));
      addTearDown(cubit.close);
      expect(await cubit.create(name: 'Wards', you: 'Sam'), isFalse);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.error, 'Couldn’t reach the server.');
    });
  });

  group(LeagueSheet, () {
    CaseBloc caseBloc() {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);
      return bloc;
    }

    Future<LeagueCubit> openSheet(
      WidgetTester tester,
      FakeLeagueRepository repo, {
      String? inviteCode,
    }) async {
      final cubit = LeagueCubit(repository: repo, inviteCode: inviteCode);
      addTearDown(cubit.close);
      await tester.pumpWithBloc(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => LeagueSheet.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        bloc: caseBloc(),
        leagues: cubit,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('a new player starts a league and lands on its board', (
      tester,
    ) async {
      final repo = FakeLeagueRepository();
      await openSheet(tester, repo);
      expect(find.byKey(const Key('league-create')), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('league-name')),
          matching: find.byType(TextField),
        ),
        'Night float',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('league-your-name')),
          matching: find.byType(TextField),
        ),
        'Sam',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('league-create-button')));
      await tester.pumpAndSettle();

      expect(repo.requests, contains('create Night float as Sam'));
      expect(find.byKey(const Key('league-board')), findsOneWidget);
      expect(find.text('Night float'), findsOneWidget);
      expect(find.text('Sam (you)'), findsOneWidget);
    });

    testWidgets('an invite link asks for a name and joins', (tester) async {
      final repo = FakeLeagueRepository(leagues: [kTestLeagues.last]);
      await openSheet(tester, repo, inviteCode: 'H8VW4N');
      expect(find.byKey(const Key('league-invite')), findsOneWidget);
      expect(find.text('MS3s'), findsOneWidget);
      // The name from the player's other league is filled in.
      expect(find.text('Sam'), findsOneWidget);

      await tester.tap(find.byKey(const Key('league-join')));
      await tester.pumpAndSettle();
      expect(repo.requests, contains('join H8VW4N as Sam'));
      expect(find.byKey(const Key('league-board')), findsOneWidget);
      expect(find.byKey(const Key('league-tab-H8VW4N')), findsOneWidget);
    });

    testWidgets('shows the board, switches period and copies the link', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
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
      final repo = FakeLeagueRepository(leagues: kTestLeagues);
      await openSheet(tester, repo);

      expect(find.text('Dr. Lee'), findsOneWidget);
      expect(find.text('Not in yet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('segment-LeaguePeriod.week')));
      await tester.pumpAndSettle();
      expect(repo.requests.last, 'board K7QM2X week');
      expect(find.text('0/1 solved'), findsOneWidget);

      await tester.tap(find.byKey(const Key('league-invite-copy')));
      await tester.pump();
      expect(copied, contains('https://call-it.test/?league=K7QM2X'));
      expect(find.text('Link copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Share invite link'), findsOneWidget);
    });

    testWidgets('leaving takes a second tap', (tester) async {
      final repo = FakeLeagueRepository(leagues: kTestLeagues);
      await openSheet(tester, repo);
      await tester.tap(find.byKey(const Key('league-leave')));
      await tester.pump();
      expect(repo.requests, isNot(contains('leave K7QM2X')));
      await tester.tap(find.byKey(const Key('league-leave')));
      await tester.pumpAndSettle();
      expect(repo.requests, contains('leave K7QM2X'));
      expect(find.text('4 West'), findsOneWidget);
    });

    testWidgets('joins by a pasted link', (tester) async {
      final repo = FakeLeagueRepository(leagues: kTestLeagues);
      await openSheet(tester, repo);
      await tester.tap(find.byKey(const Key('league-have-code')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('league-code')),
          matching: find.byType(TextField),
        ),
        'https://call-it.test/?league=H8VW4N',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('league-join')));
      await tester.pumpAndSettle();
      expect(repo.requests, contains('join H8VW4N as Sam'));
      expect(find.byKey(const Key('league-board')), findsOneWidget);
    });
  });
}
