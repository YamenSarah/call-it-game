import 'dart:convert';

import 'package:app/data/local_date.dart';
import 'package:app/stats/models/player_stats.dart';
import 'package:http/http.dart' as http;

/// The player's stats from the server. The cubit depends on this interface
/// so tests can pass a fake.
abstract interface class StatsRepository {
  /// [today] is the player's local date; the streak is counted up to it.
  Future<PlayerStats> fetch(DateTime today);
}

class HttpStatsRepository implements StatsRepository {
  new({required this._baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  @override
  Future<PlayerStats> fetch(DateTime today) async {
    final response = await _client.get(
      _baseUri
          .resolve('/api/me/stats')
          .replace(queryParameters: {'date': localDateParam(today)}),
    );
    if (response.statusCode >= 400) {
      throw StatsRepositoryException(response.statusCode);
    }
    return PlayerStats.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}

class StatsRepositoryException implements Exception {
  new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'StatsRepositoryException($statusCode)';
}
