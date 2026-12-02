import 'dart:convert';

import 'package:app/daily_case/models/case_models.dart';
import 'package:http/http.dart' as http;

/// Everything the daily case needs from the server. Blocs depend on this
/// interface so tests can pass a fake.
abstract interface class CaseRepository {
  Future<CaseView> fetchToday();

  /// [flipped] lists the cards played so far, so the server can score.
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
  });
}

class HttpCaseRepository implements CaseRepository {
  new({required this._baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  @override
  Future<CaseView> fetchToday() async {
    final response = await _client.get(_baseUri.resolve('/api/cases/today'));
    _check(response);
    return CaseView.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  @override
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
  }) async {
    final response = await _client.post(
      _baseUri.resolve('/api/plays/$playId/call'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'answer': answer,
        'flipped': [for (final type in flipped) type.name],
      }),
    );
    _check(response);
    return CallResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  void _check(http.Response response) {
    if (response.statusCode >= 400) {
      throw CaseRepositoryException(response.statusCode, response.body);
    }
  }
}

class CaseRepositoryException implements Exception {
  new(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'CaseRepositoryException($statusCode): $body';
}
