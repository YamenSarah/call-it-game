import 'dart:convert';

import 'package:app/data/local_date.dart';
import 'package:app/league/models/league.dart';
import 'package:http/http.dart' as http;

/// The player's leagues on the server. The cubit depends on this interface
/// so tests can pass a fake.
abstract interface class LeagueRepository {
  /// The player's leagues, newest joined first.
  Future<List<League>> mine();

  /// Starts a league with the player in it as [you].
  Future<League> create({required String name, required String you});

  /// What an invite shows before joining.
  Future<LeagueInvite> preview(String code);

  /// Joins by invite code as [you] (or renames the player if already in).
  Future<League> join({required String code, required String you});

  Future<void> leave(String code);

  /// [today] is the player's local date; the board counts up to it.
  Future<LeagueBoard> board(String code, LeaguePeriod period, DateTime today);

  /// The link that opens the game on this league's invite.
  Uri inviteLink(String code);
}

class HttpLeagueRepository implements LeagueRepository {
  new({required this._baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  static const _json = {'Content-Type': 'application/json'};

  Uri _api(String path, [Map<String, String>? query]) =>
      _baseUri.resolve(path).replace(queryParameters: query);

  @override
  Future<List<League>> mine() async {
    final body = _read(await _client.get(_api('/api/leagues')));
    return [
      for (final league in body['leagues'] as List<dynamic>)
        League.fromJson(league as Map<String, dynamic>),
    ];
  }

  @override
  Future<League> create({required String name, required String you}) async =>
      League.fromJson(
        _read(
          await _client.post(
            _api('/api/leagues'),
            headers: _json,
            body: jsonEncode({'name': name, 'displayName': you}),
          ),
        ),
      );

  @override
  Future<LeagueInvite> preview(String code) async => LeagueInvite.fromJson(
    _read(await _client.get(_api('/api/leagues/${Uri.encodeComponent(code)}'))),
  );

  @override
  Future<League> join({required String code, required String you}) async =>
      League.fromJson(
        _read(
          await _client.post(
            _api('/api/leagues/join'),
            headers: _json,
            body: jsonEncode({'code': code, 'displayName': you}),
          ),
        ),
      );

  @override
  Future<void> leave(String code) async {
    final response = await _client.delete(
      _api('/api/leagues/${Uri.encodeComponent(code)}/membership'),
    );
    if (response.statusCode >= 400) throw _error(response);
  }

  @override
  Future<LeagueBoard> board(
    String code,
    LeaguePeriod period,
    DateTime today,
  ) async => LeagueBoard.fromJson(
    _read(
      await _client.get(
        _api('/api/leagues/${Uri.encodeComponent(code)}/board', {
          'period': period.name,
          'date': localDateParam(today),
        }),
      ),
    ),
  );

  @override
  Uri inviteLink(String code) =>
      _baseUri.resolve('/').replace(queryParameters: {'league': code});

  Map<String, dynamic> _read(http.Response response) {
    if (response.statusCode >= 400) throw _error(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  LeagueRepositoryException _error(http.Response response) {
    String? message;
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) message = body['error'] as String?;
    } on FormatException {
      message = null;
    }
    return LeagueRepositoryException(response.statusCode, message);
  }
}

class LeagueRepositoryException implements Exception {
  new(this.statusCode, [this.message]);

  final int statusCode;

  /// The server's reason, worded for the player ("This league is full").
  final String? message;

  @override
  String toString() => 'LeagueRepositoryException($statusCode, $message)';
}
