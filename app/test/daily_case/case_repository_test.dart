import 'dart:convert';

import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/data/local_date.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group(HttpCaseRepository, () {
    test("asks for the case of the player's local date", () async {
      late Uri requested;
      final repository = HttpCaseRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        // Late evening: already tomorrow in UTC for half the world.
        now: () => DateTime(2026, 12, 2, 23, 30),
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode({
              'id': 'c1',
              'playId': 'p1',
              'chiefComplaint': 'Chest pain',
              'vitals': <String, String>{},
              'cards': <Object>[],
            }),
            200,
          );
        }),
      );

      final view = await repository.fetchToday();
      expect(view.playId, 'p1');
      expect(
        requested.toString(),
        'http://localhost:8080/api/cases/today?date=2026-12-02',
      );
    });

    test('throws on an error status', () async {
      final repository = HttpCaseRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((_) async => http.Response('nope', 503)),
      );
      await expectLater(
        repository.fetchToday(),
        throwsA(isA<CaseRepositoryException>()),
      );
    });
  });

  test('localDateParam pads the month and day', () {
    expect(localDateParam(DateTime(2027, 1, 5)), '2027-01-05');
  });
}
