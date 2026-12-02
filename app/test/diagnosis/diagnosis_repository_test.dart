import 'dart:convert';

import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group(HttpDiagnosisRepository, () {
    test('reads GET /api/diagnoses with no case or date', () async {
      late Uri requested;
      final repository = HttpDiagnosisRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode({
              'version': 1,
              'diagnoses': [
                {'name': 'Gout'},
                {
                  'name': 'Diabetic ketoacidosis',
                  'aliases': ['DKA'],
                },
              ],
            }),
            200,
          );
        }),
      );

      expect(await repository.fetchAll(), const [
        Diagnosis(name: 'Gout'),
        Diagnosis(name: 'Diabetic ketoacidosis', aliases: ['DKA']),
      ]);
      expect(requested.toString(), 'http://localhost:8080/api/diagnoses');
    });

    test('throws on an error status', () async {
      final repository = HttpDiagnosisRepository(
        baseUri: Uri.parse('http://localhost:8080/'),
        client: MockClient((_) async => http.Response('nope', 503)),
      );
      await expectLater(
        repository.fetchAll(),
        throwsA(isA<DiagnosisRepositoryException>()),
      );
    });
  });
}
