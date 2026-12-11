import 'dart:convert';

import 'package:app/daily_case/models/case_models.dart';
import 'package:app/data/local_date.dart';
import 'package:http/http.dart' as http;

/// Everything the daily case needs from the server. Blocs depend on this
/// interface so tests can pass a fake.
abstract interface class CaseRepository {
  Future<CaseView> fetchToday();

  /// [flipped] lists the cards played so far (flip mode) and [orders] the
  /// item ids ordered (pick mode), so the server can score.
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
    List<String> orders = const [],
  });

  /// Tells the server a card was flipped, so a reload keeps it.
  Future<void> flip({required String playId, required CardType card});

  /// Orders workup items in a pick-mode case. The server charges their
  /// minutes and returns every order so far with its result.
  Future<OrderUpdate> order({
    required String playId,
    required List<String> items,
  });
}

class HttpCaseRepository implements CaseRepository {
  new({
    required this._baseUri,
    http.Client? client,
    DateTime Function()? now,
    this.previewCaseId,
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now;

  final Uri _baseUri;
  final http.Client _client;
  final DateTime Function() _now;

  /// Staging's case preview (`/?case=<id>`, linked from `/preview`): play
  /// this case instead of today's, in a fresh play the server doesn't save.
  /// Only a server with `CASE_PREVIEW=on` answers these calls.
  final String? previewCaseId;

  /// Sends the player's local date, so the case changes at their midnight
  /// and the play is filed under the same day the stats ask for.
  @override
  Future<CaseView> fetchToday() async {
    final preview = previewCaseId;
    final response = await _client.get(
      preview != null
          ? _baseUri.resolve(
              '/api/preview/cases/${Uri.encodeComponent(preview)}',
            )
          : _baseUri
                .resolve('/api/cases/today')
                .replace(queryParameters: {'date': localDateParam(_now())}),
    );
    _check(response);
    return CaseView.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  @override
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
    List<String> orders = const [],
  }) async {
    final response = await _client.post(
      _baseUri.resolve(
        previewCaseId != null
            ? '/api/preview/plays/$playId/call'
            : '/api/plays/$playId/call',
      ),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'answer': answer,
        'flipped': orders.isNotEmpty
            ? orders
            : [for (final type in flipped) type.name],
      }),
    );
    _check(response);
    return CallResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> flip({required String playId, required CardType card}) async {
    // A preview play isn't saved, so there is nothing to record.
    if (previewCaseId != null) return;
    final response = await _client.post(
      _baseUri.resolve('/api/plays/$playId/flip'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'card': card.name}),
    );
    _check(response);
  }

  @override
  Future<OrderUpdate> order({
    required String playId,
    required List<String> items,
  }) async {
    final response = await _client.post(
      _baseUri.resolve(
        previewCaseId != null
            ? '/api/preview/plays/$playId/order'
            : '/api/plays/$playId/order',
      ),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'items': items}),
    );
    _check(response);
    return OrderUpdate.fromJson(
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
